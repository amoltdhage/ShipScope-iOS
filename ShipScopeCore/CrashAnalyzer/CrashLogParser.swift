import Foundation

/// Pure-Foundation parser for Apple classic `.crash` logs and `.ips` JSON reports.
public struct CrashLogParser: Sendable {
    public init() {}

    public func parse(_ raw: String) -> Result<CrashReport, CrashParseError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .failure(.emptyInput)
        }

        if trimmed.hasPrefix("{") {
            if let ipsReport = parseIPS(trimmed, rawOriginal: raw) {
                return .success(ipsReport)
            }
        }

        if let classicReport = parseClassic(trimmed, rawOriginal: raw) {
            return .success(classicReport)
        }

        return .failure(.unrecognizedFormat)
    }

    // MARK: - Classic .crash parser

    private func parseClassic(_ input: String, rawOriginal: String) -> CrashReport? {
        let lines = input.components(separatedBy: .newlines)

        var processName = "Unknown Process"
        var pid: String?
        var hardwareModel: String?
        var osVersion: String?
        var date: String?
        var exceptionType: String?
        var exceptionCodes: String?
        var terminationReason: String?
        var terminationDescription: String?
        var jetsamEvent: String?
        var asiLines: [String] = []
        var collectingASI = false

        var threads: [CrashThread] = []
        var currentThreadIndex: Int?
        var currentThreadName: String?
        var currentThreadCrashed = false
        var currentFrames: [StackFrame] = []

        func flushThread() {
            if let idx = currentThreadIndex {
                threads.append(
                    CrashThread(
                        index: idx,
                        name: currentThreadName,
                        isCrashed: currentThreadCrashed,
                        frames: currentFrames
                    )
                )
            }
            currentThreadIndex = nil
            currentThreadName = nil
            currentThreadCrashed = false
            currentFrames = []
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if let threadMatch = matchThreadHeader(trimmed) {
                collectingASI = false
                flushThread()
                currentThreadIndex = threadMatch.index
                currentThreadName = threadMatch.name
                currentThreadCrashed = threadMatch.isCrashed
                continue
            }

            if currentThreadIndex != nil {
                if trimmed.isEmpty {
                    flushThread()
                    continue
                }
                if let frame = parseFrame(trimmed, processName: processName) {
                    currentFrames.append(frame)
                    continue
                }
            }

            if trimmed.hasPrefix("Application Specific Information:") {
                collectingASI = true
                let inlineValue = valueAfterColon(trimmed, prefix: "Application Specific Information:")
                if !inlineValue.isEmpty {
                    asiLines.append(inlineValue)
                }
                continue
            }

            if collectingASI {
                if trimmed.isEmpty || isKnownHeader(trimmed) {
                    collectingASI = false
                } else {
                    asiLines.append(trimmed)
                    continue
                }
            }

            if trimmed.hasPrefix("Process:") {
                let rawProc = valueAfterColon(trimmed, prefix: "Process:")
                let parsed = parseProcessField(rawProc)
                processName = parsed.name
                pid = parsed.pid
            } else if trimmed.hasPrefix("Hardware Model:") {
                hardwareModel = valueAfterColon(trimmed, prefix: "Hardware Model:")
            } else if trimmed.hasPrefix("OS Version:") {
                osVersion = valueAfterColon(trimmed, prefix: "OS Version:")
            } else if trimmed.hasPrefix("Date/Time:") {
                date = valueAfterColon(trimmed, prefix: "Date/Time:")
            } else if trimmed.hasPrefix("Exception Type:") {
                exceptionType = valueAfterColon(trimmed, prefix: "Exception Type:")
            } else if trimmed.hasPrefix("Exception Codes:") {
                exceptionCodes = valueAfterColon(trimmed, prefix: "Exception Codes:")
            } else if trimmed.hasPrefix("Termination Reason:") {
                terminationReason = valueAfterColon(trimmed, prefix: "Termination Reason:")
            } else if trimmed.hasPrefix("Termination Description:") {
                terminationDescription = valueAfterColon(trimmed, prefix: "Termination Description:")
            } else if trimmed.hasPrefix("Jetsam Event:") {
                jetsamEvent = valueAfterColon(trimmed, prefix: "Jetsam Event:")
            }
        }

        flushThread()

        let hasSignature = exceptionType != nil
            || terminationReason != nil
            || terminationDescription != nil
            || !threads.isEmpty

        guard hasSignature else {
            return nil
        }

        let mergedDescription = [terminationDescription, jetsamEvent]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        let asiText = asiLines.isEmpty ? nil : asiLines.joined(separator: "\n")

        let kind = classifyKind(
            exceptionType: exceptionType,
            exceptionCodes: exceptionCodes,
            terminationReason: terminationReason,
            terminationDescription: mergedDescription.isEmpty ? nil : mergedDescription,
            asi: asiText
        )

        let retaggedThreads = threads.map { thread in
            CrashThread(
                index: thread.index,
                name: thread.name,
                isCrashed: thread.isCrashed,
                frames: thread.frames.map { frame in
                    let isApp = frame.binary == processName
                    let isTrap = isSwiftTrap(
                        symbol: frame.symbol,
                        kind: kind,
                        isCrashedThread: thread.isCrashed,
                        frameIndex: frame.index,
                        isAppBinary: isApp
                    )
                    return StackFrame(
                        index: frame.index,
                        binary: frame.binary,
                        address: frame.address,
                        symbol: frame.symbol,
                        offset: frame.offset,
                        location: frame.location,
                        isAppBinary: isApp,
                        isSwiftRuntimeTrap: isTrap
                    )
                }
            )
        }

        let crashedIndex = retaggedThreads.first(where: \.isCrashed)?.index
        let severity = computeSeverity(kind: kind, threads: retaggedThreads, crashedThreadIndex: crashedIndex)

        return CrashReport(
            processName: processName,
            pid: pid,
            hardwareModel: hardwareModel,
            osVersion: osVersion,
            date: date,
            exceptionType: exceptionType,
            exceptionCodes: exceptionCodes,
            terminationReason: terminationReason,
            terminationDescription: mergedDescription.isEmpty ? nil : mergedDescription,
            applicationSpecificInfo: asiText,
            kind: kind,
            severityScore: severity,
            threads: retaggedThreads,
            crashedThreadIndex: crashedIndex,
            rawLog: rawOriginal
        )
    }

    // MARK: - .ips JSON parser

    private func parseIPS(_ input: String, rawOriginal: String) -> CrashReport? {
        // Apple .ips files commonly start with a single-line JSON header followed by the body JSON.
        let lines = input.components(separatedBy: .newlines)
        var headerDict: [String: Any]?
        var payloadDict: [String: Any]?

        if let firstLine = lines.first,
           lines.count > 1,
           let headerData = firstLine.data(using: .utf8),
           let firstObj = try? JSONSerialization.jsonObject(with: headerData) as? [String: Any] {
            let remaining = lines.dropFirst().joined(separator: "\n")
            if let bodyData = remaining.data(using: .utf8),
               let bodyObj = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any] {
                headerDict = firstObj
                payloadDict = bodyObj
            }
        }

        if payloadDict == nil,
           let fullData = input.data(using: .utf8),
           let fullObj = try? JSONSerialization.jsonObject(with: fullData) as? [String: Any] {
            payloadDict = fullObj
        }

        guard let payload = payloadDict else {
            return nil
        }

        let processName = (payload["procName"] as? String)
            ?? (headerDict?["app_name"] as? String)
            ?? "Unknown Process"
        let pid = (payload["pid"] as? Int).map(String.init)
        let hardwareModel = payload["modelCode"] as? String
        let date = (payload["captureTime"] as? String) ?? (headerDict?["timestamp"] as? String)

        var osVersion: String?
        if let osObj = payload["osVersion"] as? [String: Any] {
            let train = osObj["train"] as? String
            let build = osObj["build"] as? String
            osVersion = [train, build.map { "(\($0))" }].compactMap { $0 }.joined(separator: " ")
        } else if let osStr = headerDict?["os_version"] as? String {
            osVersion = osStr
        }

        let exceptionObj = payload["exception"] as? [String: Any]
        let excType = exceptionObj?["type"] as? String
        let excSignal = exceptionObj?["signal"] as? String
        let exceptionType: String? = switch (excType, excSignal) {
        case let (.some(type), .some(sig)): "\(type) (\(sig))"
        case let (.some(type), .none): type
        case let (.none, .some(sig)): sig
        case (.none, .none): nil
        }
        let exceptionCodes = (exceptionObj?["codes"] as? String) ?? (exceptionObj?["subtype"] as? String)

        let terminationObj = payload["termination"] as? [String: Any]
        let termNamespace = terminationObj?["namespace"] as? String
        let termCode = terminationObj?["code"].map { "\($0)" }
        let terminationReason: String? = if let termNamespace {
            "Namespace \(termNamespace)\(termCode.map { ", Code \($0)" } ?? "")"
        } else {
            nil
        }
        let terminationDescription = terminationObj?["indicator"] as? String

        var asiText: String?
        if let asiDict = payload["asi"] as? [String: [String]] {
            let flattened = asiDict.values.flatMap { $0 }
            if !flattened.isEmpty {
                asiText = flattened.joined(separator: "\n")
            }
        }

        let usedImages = (payload["usedImages"] as? [[String: Any]]) ?? []
        let faultingThread = payload["faultingThread"] as? Int
        let rawThreads = (payload["threads"] as? [[String: Any]]) ?? []

        let kind = classifyKind(
            exceptionType: exceptionType,
            exceptionCodes: exceptionCodes,
            terminationReason: terminationReason,
            terminationDescription: terminationDescription,
            asi: asiText
        )

        var threads: [CrashThread] = []
        for (idx, rawThread) in rawThreads.enumerated() {
            let threadID = (rawThread["id"] as? Int) ?? idx
            let threadNumber = (rawThread["threadIndex"] as? Int) ?? idx
            let threadName = rawThread["name"] as? String
            let isCrashed = (rawThread["triggered"] as? Bool == true) || (faultingThread == idx)
            let rawFrames = (rawThread["frames"] as? [[String: Any]]) ?? []

            let frames: [StackFrame] = rawFrames.enumerated().map { frameIdx, frameDict in
                let imageIndex = frameDict["imageIndex"] as? Int
                let imageName: String = if let imageIndex, usedImages.indices.contains(imageIndex) {
                    (usedImages[imageIndex]["name"] as? String) ?? "unknown"
                } else {
                    "unknown"
                }
                let symbol = (frameDict["symbol"] as? String) ?? "0x0"
                let offset = (frameDict["symbolLocation"] as? Int).map(String.init)
                let imageOffset = frameDict["imageOffset"] as? Int
                let address = imageOffset.map { String(format: "0x%llx", UInt64($0)) } ?? "0x0"
                let sourceFile = frameDict["sourceFile"] as? String
                let sourceLine = frameDict["sourceLine"] as? Int
                let location: String? = switch (sourceFile, sourceLine) {
                case let (.some(file), .some(line)): "\(file):\(line)"
                case let (.some(file), .none): file
                default: nil
                }

                let isApp = imageName == processName
                let isTrap = isSwiftTrap(
                    symbol: symbol,
                    kind: kind,
                    isCrashedThread: isCrashed,
                    frameIndex: frameIdx,
                    isAppBinary: isApp
                )

                return StackFrame(
                    index: frameIdx,
                    binary: imageName,
                    address: address,
                    symbol: symbol,
                    offset: offset,
                    location: location,
                    isAppBinary: isApp,
                    isSwiftRuntimeTrap: isTrap
                )
            }

            threads.append(
                CrashThread(
                    index: threadNumber == 0 && threadID != 0 && rawThreads.count > 1 ? idx : threadNumber,
                    name: threadName,
                    isCrashed: isCrashed,
                    frames: frames
                )
            )
        }

        let hasUsefulContent = exceptionType != nil
            || terminationReason != nil
            || terminationDescription != nil
            || !threads.isEmpty

        guard hasUsefulContent else {
            return nil
        }

        let crashedIdx = threads.first(where: \.isCrashed)?.index
        let severity = computeSeverity(kind: kind, threads: threads, crashedThreadIndex: crashedIdx)

        return CrashReport(
            processName: processName,
            pid: pid,
            hardwareModel: hardwareModel,
            osVersion: osVersion,
            date: date,
            exceptionType: exceptionType,
            exceptionCodes: exceptionCodes,
            terminationReason: terminationReason,
            terminationDescription: terminationDescription,
            applicationSpecificInfo: asiText,
            kind: kind,
            severityScore: severity,
            threads: threads,
            crashedThreadIndex: crashedIdx,
            rawLog: rawOriginal
        )
    }

    // MARK: - Helpers

    private func valueAfterColon(_ line: String, prefix: String) -> String {
        String(line.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
    }

    private func isKnownHeader(_ line: String) -> Bool {
        let prefixes = [
            "Incident Identifier:", "Date/Time:", "Hardware Model:", "Process:",
            "Path:", "OS Version:", "Exception Type:", "Exception Codes:",
            "Exception Subcode:", "Termination Reason:", "Termination Description:",
            "Jetsam Event:", "Thread "
        ]
        return prefixes.contains { line.hasPrefix($0) }
    }

    private func parseProcessField(_ raw: String) -> (name: String, pid: String?) {
        guard let open = raw.lastIndex(of: "["),
              let close = raw.lastIndex(of: "]"),
              open < close else {
            return (raw.isEmpty ? "Unknown Process" : raw, nil)
        }
        let name = String(raw[..<open]).trimmingCharacters(in: .whitespaces)
        let pid = String(raw[raw.index(after: open)..<close]).trimmingCharacters(in: .whitespaces)
        return (name.isEmpty ? "Unknown Process" : name, pid.isEmpty ? nil : pid)
    }

    private func matchThreadHeader(_ line: String) -> (index: Int, name: String?, isCrashed: Bool)? {
        let pattern = #"^Thread\s+(\d+)(?:\s+name:\s*(.+?))?(\s+Crashed)?\s*:\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let indexRange = Range(match.range(at: 1), in: line),
              let idx = Int(line[indexRange]) else {
            // Also support "Thread 0 name: ... Crashed:" or "Thread 0 Crashed:"
            let fallbackPattern = #"^Thread\s+(\d+)(?:\s+(Crashed))?\s*:"#
            guard let fbRegex = try? NSRegularExpression(pattern: fallbackPattern),
                  let fbMatch = fbRegex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                  let fbIdxRange = Range(fbMatch.range(at: 1), in: line),
                  let fbIdx = Int(line[fbIdxRange]) else {
                return nil
            }
            let crashed = fbMatch.range(at: 2).location != NSNotFound
            return (fbIdx, nil, crashed)
        }
        let name: String? = if let nameRange = Range(match.range(at: 2), in: line) {
            String(line[nameRange]).trimmingCharacters(in: .whitespaces)
        } else {
            nil
        }
        let isCrashed = match.range(at: 3).location != NSNotFound || line.contains("Crashed:")
        return (idx, name, isCrashed)
    }

    private func parseFrame(_ line: String, processName: String) -> StackFrame? {
        // Matches classic stack lines, optionally with "+ offset" and "(File.swift:123)"
        let pattern = #"^\s*(\d+)\s+(\S+)\s+(0x[0-9a-fA-F]+)\s+(.+?)(?:\s+\+\s+(\S+))?(?:\s+\(([^)]+)\))?\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let idxRange = Range(match.range(at: 1), in: line),
              let idx = Int(line[idxRange]),
              let binRange = Range(match.range(at: 2), in: line),
              let addrRange = Range(match.range(at: 3), in: line),
              let symRange = Range(match.range(at: 4), in: line) else {
            return nil
        }

        let binary = String(line[binRange])
        let address = String(line[addrRange])
        let symbol = String(line[symRange]).trimmingCharacters(in: .whitespaces)

        let offset: String? = if let r = Range(match.range(at: 5), in: line) {
            String(line[r])
        } else {
            nil
        }
        let location: String? = if let r = Range(match.range(at: 6), in: line) {
            String(line[r])
        } else {
            nil
        }

        return StackFrame(
            index: idx,
            binary: binary,
            address: address,
            symbol: symbol,
            offset: offset,
            location: location,
            isAppBinary: binary == processName,
            isSwiftRuntimeTrap: false
        )
    }

    private func classifyKind(
        exceptionType: String?,
        exceptionCodes: String?,
        terminationReason: String?,
        terminationDescription: String?,
        asi: String?
    ) -> CrashKind {
        let combined = [exceptionType, exceptionCodes, terminationReason, terminationDescription, asi]
            .compactMap { $0 }
            .joined(separator: " ")
            .uppercased()

        if combined.contains("JETSAM") || combined.contains("PHYS_FOOTPRINT") || combined.contains("PER-PROCESS-LIMIT") {
            return .oom
        }
        if combined.contains("8BADF00D") || combined.contains("DEAD10CC") || combined.contains("RUNNINGBOARD") || combined.contains("WATCHDOG") {
            return .watchdog
        }
        if combined.contains("EXC_BAD_ACCESS") || combined.contains("SIGSEGV") || combined.contains("SIGBUS") {
            return .badAccess
        }
        if combined.contains("EXC_BAD_INSTRUCTION") || combined.contains("SIGILL") {
            return .badInstruction
        }
        if combined.contains("EXC_BREAKPOINT") || combined.contains("SIGTRAP") {
            return .breakpoint
        }
        if combined.contains("EXC_CRASH") || combined.contains("SIGABRT") || combined.contains("SIGKILL") {
            return .crash
        }
        return .unknown
    }

    private func isSwiftTrap(
        symbol: String,
        kind: CrashKind,
        isCrashedThread: Bool,
        frameIndex: Int,
        isAppBinary: Bool
    ) -> Bool {
        let lower = symbol.lowercased()
        if lower.contains("_swift_stdlib_reportfatalerror")
            || lower.contains("swift_unexpectederror")
            || lower.contains("_assertionfailure")
            || lower.contains("fatalerror") {
            return true
        }
        if kind == .badInstruction && isCrashedThread && frameIndex == 0 && isAppBinary {
            return true
        }
        return false
    }

    private func computeSeverity(
        kind: CrashKind,
        threads: [CrashThread],
        crashedThreadIndex: Int?
    ) -> Int {
        let crashedThread = crashedThreadIndex.flatMap { idx in threads.first(where: { $0.index == idx }) }
            ?? threads.first(where: \.isCrashed)
            ?? threads.first

        let firstAppFrameIndex = crashedThread?.frames.firstIndex(where: \.isAppBinary) ?? 0
        let penalty = min(10, firstAppFrameIndex)
        return max(10, min(100, kind.severityBase - penalty))
    }
}
