import Foundation

public enum CrashKind: String, Codable, Sendable, CaseIterable {
    case badAccess
    case badInstruction
    case breakpoint
    case watchdog
    case oom
    case crash
    case unknown

    public var displayName: String {
        switch self {
        case .badAccess: "EXC_BAD_ACCESS"
        case .badInstruction: "EXC_BAD_INSTRUCTION"
        case .breakpoint: "EXC_BREAKPOINT"
        case .watchdog: "Watchdog Timeout"
        case .oom: "Jetsam OOM"
        case .crash: "EXC_CRASH"
        case .unknown: "Unknown Signal"
        }
    }

    public var explanation: String {
        switch self {
        case .badAccess:
            return "The app touched memory it must not have — typically a use-after-free, an over-released object, or dereferencing nil at the C/ObjC layer."
        case .badInstruction:
            return "The CPU executed an illegal instruction. In Swift this is almost always a fatal runtime trap — force unwrap of nil, out-of-bounds array access, or a fatalError()."
        case .breakpoint:
            return "Execution stopped at a trap breakpoint — commonly an uncaught NSException (unrecognized selector) or a precondition failure."
        case .watchdog:
            return "The system killed the app for taking too long — main-thread blocking on launch or background task expiry."
        case .oom:
            return "Jetsam terminated the app for exceeding its memory limit; these often leave no stack trace — look for image caches and retain cycles."
        case .crash:
            return "The process terminated abnormally via abort() or system kill; check Termination Reason and Application Specific Information for the root cause."
        case .unknown:
            return "The log does not match a common Mach exception class. Inspect the termination header and top frames of the faulting thread."
        }
    }

    public var causesAndFixes: [String] {
        switch self {
        case .badAccess:
            return [
                "Access to a deallocated instance via an unowned or unsafe pointer — audit `unowned` captures and `UnsafeMutablePointer` lifetimes.",
                "Data race mutating a shared reference or cache across threads without isolation — protect shared state with an `actor` or `OSAllocatedUnfairLock`.",
                "Enable Address Sanitizer (ASan) and Zombie Objects in your Xcode Run scheme to catch the allocation and free sites."
            ]
        case .badInstruction:
            return [
                "Force unwrapping an optional (`!`) or `try!` at runtime — replace with `guard let` and explicit error handling.",
                "Array index out of bounds or integer overflow — validate collection bounds before subscripting.",
                "Swift runtime `fatalError()` or `preconditionFailure()` — inspect the exact source file and line in the top app frame."
            ]
        case .breakpoint:
            return [
                "Uncaught `NSInvalidArgumentException` (`unrecognized selector`) — verify `@IBAction` connections, delegate conformance, and Objective-C selector signatures.",
                "Swift `assert` / `precondition` trap in release builds — inspect Application Specific Information for the failing condition.",
                "Set an All Objective-C Exceptions breakpoint in Xcode to pause at the exact throw site instead of `objc_exception_throw`."
            ]
        case .watchdog:
            return [
                "Synchronous I/O, semaphore wait (`DispatchSemaphore.wait`), or heavy parsing on the main thread during `application(_:didFinishLaunching:)` or scene activation.",
                "Move startup work into an async `Task` off the main actor and render a lightweight initial state immediately.",
                "Check for `0xdead10cc` (holding a SQLite/file lock while suspended in background) — close or checkpoint database handles before suspension."
            ]
        case .oom:
            return [
                "Decoding full-resolution images into memory without downsampling — downsample to target point size with `CGImageSourceCreateThumbnailAtIndex`.",
                "Unbounded `NSCache` or in-memory asset dictionaries — set `totalCostLimit` and purge caches on `UIApplication.didReceiveMemoryWarningNotification`.",
                "Retain cycles holding view controllers or media buffers — profile Allocations and Memory Graph Debugger for abandoned objects."
            ]
        case .crash, .unknown:
            return [
                "Check `Termination Reason` and `Application Specific Information` for system-provided exit codes.",
                "Symbolicate raw offsets with `atos` or Xcode Organizer using the matching build dSYM.",
                "Reproduce with Thread Sanitizer (TSan) and Main Thread Checker enabled."
            ]
        }
    }

    var severityBase: Int {
        switch self {
        case .badAccess: 90
        case .badInstruction: 85
        case .breakpoint: 80
        case .crash: 75
        case .oom: 70
        case .watchdog: 60
        case .unknown: 40
        }
    }
}

public struct StackFrame: Identifiable, Equatable, Sendable {
    public let id: String
    public let index: Int
    public let binary: String
    public let address: String
    public let symbol: String
    public let offset: String?
    public let location: String?
    public let isAppBinary: Bool
    public let isSwiftRuntimeTrap: Bool

    public init(
        index: Int,
        binary: String,
        address: String,
        symbol: String,
        offset: String? = nil,
        location: String? = nil,
        isAppBinary: Bool = false,
        isSwiftRuntimeTrap: Bool = false
    ) {
        self.id = "\(index)-\(address)-\(binary)"
        self.index = index
        self.binary = binary
        self.address = address
        self.symbol = symbol
        self.offset = offset
        self.location = location
        self.isAppBinary = isAppBinary
        self.isSwiftRuntimeTrap = isSwiftRuntimeTrap
    }

    public var formattedLine: String {
        var line = String(format: "%-3d %-26@ %@ %@", index, binary as NSString, address, symbol)
        if let offset {
            line += " + \(offset)"
        }
        if let location {
            line += " (\(location))"
        }
        return line
    }

    public var accessibilityDescription: String {
        var parts = ["frame \(index)", binary, symbol]
        if let location {
            parts.append("at \(location)")
        }
        return parts.joined(separator: ", ")
    }
}

public struct CrashThread: Identifiable, Equatable, Sendable {
    public let id: Int
    public let index: Int
    public let name: String?
    public let isCrashed: Bool
    public let frames: [StackFrame]

    public init(index: Int, name: String? = nil, isCrashed: Bool, frames: [StackFrame]) {
        self.id = index
        self.index = index
        self.name = name
        self.isCrashed = isCrashed
        self.frames = frames
    }

    public var headerTitle: String {
        var title = "Thread \(index)"
        if let name, !name.isEmpty {
            title += " (\(name))"
        }
        if isCrashed {
            title += " · Crashed"
        }
        return title
    }
}

public struct CrashReport: Equatable, Sendable {
    public let processName: String
    public let pid: String?
    public let hardwareModel: String?
    public let osVersion: String?
    public let date: String?
    public let exceptionType: String?
    public let exceptionCodes: String?
    public let terminationReason: String?
    public let terminationDescription: String?
    public let applicationSpecificInfo: String?
    public let kind: CrashKind
    public let severityScore: Int
    public let threads: [CrashThread]
    public let crashedThreadIndex: Int?
    public let rawLog: String

    public init(
        processName: String,
        pid: String? = nil,
        hardwareModel: String? = nil,
        osVersion: String? = nil,
        date: String? = nil,
        exceptionType: String? = nil,
        exceptionCodes: String? = nil,
        terminationReason: String? = nil,
        terminationDescription: String? = nil,
        applicationSpecificInfo: String? = nil,
        kind: CrashKind,
        severityScore: Int,
        threads: [CrashThread],
        crashedThreadIndex: Int?,
        rawLog: String
    ) {
        self.processName = processName
        self.pid = pid
        self.hardwareModel = hardwareModel
        self.osVersion = osVersion
        self.date = date
        self.exceptionType = exceptionType
        self.exceptionCodes = exceptionCodes
        self.terminationReason = terminationReason
        self.terminationDescription = terminationDescription
        self.applicationSpecificInfo = applicationSpecificInfo
        self.kind = kind
        self.severityScore = severityScore
        self.threads = threads
        self.crashedThreadIndex = crashedThreadIndex
        self.rawLog = rawLog
    }

    public var severityLabel: String {
        switch severityScore {
        case 80...100: "Critical"
        case 60..<80: "High"
        case 40..<60: "Elevated"
        default: "Low"
        }
    }

    public var crashedThread: CrashThread? {
        if let idx = crashedThreadIndex {
            return threads.first { $0.index == idx }
        }
        return threads.first(where: \.isCrashed) ?? threads.first
    }

    public var otherThreads: [CrashThread] {
        let crashedID = crashedThread?.id
        return threads.filter { $0.id != crashedID }
    }

    public func formattedExport() -> String {
        var lines: [String] = []
        lines.append("ShipScope Crash Analysis Report")
        lines.append("===============================")
        lines.append("Process: \(processName)\(pid.map { " [\($0)]" } ?? "")")
        if let osVersion { lines.append("OS Version: \(osVersion)") }
        if let hardwareModel { lines.append("Hardware: \(hardwareModel)") }
        if let date { lines.append("Date: \(date)") }
        lines.append("Classification: \(kind.displayName)")
        lines.append("Severity: \(severityScore)/100 (\(severityLabel))")
        if let exceptionType { lines.append("Exception Type: \(exceptionType)") }
        if let exceptionCodes { lines.append("Exception Codes: \(exceptionCodes)") }
        if let terminationReason { lines.append("Termination Reason: \(terminationReason)") }
        if let terminationDescription { lines.append("Termination Description: \(terminationDescription)") }
        if let asi = applicationSpecificInfo {
            lines.append("")
            lines.append("Application Specific Information:")
            lines.append(asi)
        }
        lines.append("")
        lines.append("Diagnosis:")
        lines.append(kind.explanation)
        lines.append("")
        lines.append("Recommended Checks:")
        for (idx, fix) in kind.causesAndFixes.enumerated() {
            lines.append("\(idx + 1). \(fix)")
        }
        if let crashed = crashedThread, !crashed.frames.isEmpty {
            lines.append("")
            lines.append(crashed.headerTitle)
            for frame in crashed.frames {
                lines.append(frame.formattedLine)
            }
        }
        return lines.joined(separator: "\n")
    }
}

public enum CrashParseError: LocalizedError, Equatable, Sendable {
    case emptyInput
    case unrecognizedFormat

    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "Paste or import a crash log before running analysis."
        case .unrecognizedFormat:
            return "No iOS crash signature found. Expected an Apple .crash report or .ips JSON payload."
        }
    }
}
