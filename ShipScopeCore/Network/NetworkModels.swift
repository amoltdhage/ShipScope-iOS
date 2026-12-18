import Foundation

public enum HTTPMethod: String, CaseIterable, Codable, Sendable, Identifiable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"

    public var id: String { rawValue }

    public var supportsBody: Bool {
        self != .get
    }
}

public struct HTTPHeaderField: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var value: String

    public init(id: UUID = UUID(), name: String, value: String) {
        self.id = id
        self.name = name
        self.value = value
    }
}

public enum StatusFamily: String, Codable, Sendable {
    case informational = "Informational"
    case success = "Success"
    case redirection = "Redirection"
    case clientError = "ClientError"
    case serverError = "ServerError"
    case unknown = "Unknown"

    public init(statusCode: Int) {
        switch statusCode {
        case 100..<200: self = .informational
        case 200..<300: self = .success
        case 300..<400: self = .redirection
        case 400..<500: self = .clientError
        case 500..<600: self = .serverError
        default: self = .unknown
        }
    }
}

public struct NetworkRequest: Identifiable, Equatable, Sendable {
    public let id: UUID
    public var method: HTTPMethod
    public var urlString: String
    public var headers: [HTTPHeaderField]
    public var body: String

    public init(
        id: UUID = UUID(),
        method: HTTPMethod = .get,
        urlString: String,
        headers: [HTTPHeaderField] = [
            HTTPHeaderField(name: "Accept", value: "application/json")
        ],
        body: String = ""
    ) {
        self.id = id
        self.method = method
        self.urlString = urlString
        self.headers = headers
        self.body = body
    }

    /// Generates a copy-pasteable cURL command matching the configured request.
    public func curlEquivalent() -> String {
        var components: [String] = ["curl", "-X", method.rawValue]

        var effectiveHeaders = headers.filter {
            !$0.name.trimmingCharacters(in: .whitespaces).isEmpty
        }

        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if method.supportsBody && !trimmedBody.isEmpty {
            let hasContentType = effectiveHeaders.contains {
                $0.name.caseInsensitiveCompare("Content-Type") == .orderedSame
            }
            if !hasContentType {
                effectiveHeaders.append(
                    HTTPHeaderField(name: "Content-Type", value: "application/json")
                )
            }
        }

        for header in effectiveHeaders {
            let escaped = shellSingleQuoted("\(header.name): \(header.value)")
            components.append("-H \(escaped)")
        }

        if method.supportsBody && !trimmedBody.isEmpty {
            components.append("-d \(shellSingleQuoted(trimmedBody))")
        }

        components.append(shellSingleQuoted(urlString))
        return components.joined(separator: " ")
    }

    private func shellSingleQuoted(_ value: String) -> String {
        "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }
}

public struct NetworkResponse: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let request: NetworkRequest
    public let statusCode: Int
    public let headers: [String: String]
    public let bodyData: Data
    public let latencyMs: Double
    public let timestamp: Date

    public init(
        id: UUID = UUID(),
        request: NetworkRequest,
        statusCode: Int,
        headers: [String: String],
        bodyData: Data,
        latencyMs: Double,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.request = request
        self.statusCode = statusCode
        self.headers = headers
        self.bodyData = bodyData
        self.latencyMs = latencyMs
        self.timestamp = timestamp
    }

    public var statusFamily: StatusFamily {
        StatusFamily(statusCode: statusCode)
    }

    public var sortedHeaders: [(key: String, value: String)] {
        headers.sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
    }

    public var formattedByteSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(bodyData.count), countStyle: .memory)
    }

    public var formattedLatency: String {
        String(format: "%.0f ms", latencyMs)
    }

    public var prettyPrintedBody: String {
        guard !bodyData.isEmpty else {
            return "(empty body)"
        }
        if let jsonObj = try? JSONSerialization.jsonObject(with: bodyData),
           let prettyData = try? JSONSerialization.data(
               withJSONObject: jsonObj,
               options: [.prettyPrinted, .sortedKeys]
           ),
           let prettyString = String(data: prettyData, encoding: .utf8) {
            return prettyString
        }
        if let utf8 = String(data: bodyData, encoding: .utf8) {
            return utf8
        }
        return "<binary payload, \(bodyData.count) bytes>"
    }
}

public enum NetworkInspectorError: LocalizedError, Equatable, Sendable {
    case invalidURL(String)
    case nonHTTPResponse
    case transportFailure(String)

    public var errorDescription: String? {
        switch self {
        case let .invalidURL(raw):
            return "Invalid URL: \"\(raw)\". Include a scheme such as https://."
        case .nonHTTPResponse:
            return "Received a non-HTTP response from the transport layer."
        case let .transportFailure(message):
            return message
        }
    }
}
