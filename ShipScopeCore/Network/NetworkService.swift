import Foundation

public protocol NetworkServiceProtocol: Sendable {
    func send(_ request: NetworkRequest) async throws -> NetworkResponse
}

public struct URLSessionNetworkService: NetworkServiceProtocol {
    private let session: URLSession
    private let timeoutInterval: TimeInterval

    public init(session: URLSession = .shared, timeoutInterval: TimeInterval = 15) {
        self.session = session
        self.timeoutInterval = timeoutInterval
    }

    public func send(_ request: NetworkRequest) async throws -> NetworkResponse {
        let trimmedURL = request.urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            throw NetworkInspectorError.invalidURL(request.urlString)
        }

        var urlRequest = URLRequest(url: url, timeoutInterval: timeoutInterval)
        urlRequest.httpMethod = request.method.rawValue

        var appliedContentType = false
        for header in request.headers {
            let key = header.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty else { continue }
            if key.caseInsensitiveCompare("Content-Type") == .orderedSame {
                appliedContentType = true
            }
            urlRequest.setValue(header.value, forHTTPHeaderField: key)
        }

        if request.method.supportsBody {
            let trimmedBody = request.body.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedBody.isEmpty {
                urlRequest.httpBody = Data(trimmedBody.utf8)
                if !appliedContentType {
                    urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
                }
            }
        }

        let clock = ContinuousClock()
        let start = clock.now
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw NetworkInspectorError.transportFailure(error.localizedDescription)
        }
        let elapsed = start.duration(to: clock.now)
        let latencyMs = Double(elapsed.components.seconds) * 1000.0
            + Double(elapsed.components.attoseconds) / 1e15

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkInspectorError.nonHTTPResponse
        }

        var normalizedHeaders: [String: String] = [:]
        for (rawKey, rawValue) in httpResponse.allHeaderFields {
            normalizedHeaders[String(describing: rawKey)] = String(describing: rawValue)
        }

        return NetworkResponse(
            request: request,
            statusCode: httpResponse.statusCode,
            headers: normalizedHeaders,
            bodyData: data,
            latencyMs: latencyMs
        )
    }
}

public struct MockNetworkService: NetworkServiceProtocol {
    public typealias Handler = @Sendable (NetworkRequest) async throws -> NetworkResponse

    private let handler: Handler

    public init(handler: @escaping Handler) {
        self.handler = handler
    }

    public static func stubbed(
        statusCode: Int,
        headers: [String: String] = ["Content-Type": "application/json"],
        body: String = "{\"ok\":true}",
        latencyMs: Double = 42
    ) -> MockNetworkService {
        MockNetworkService { request in
            NetworkResponse(
                request: request,
                statusCode: statusCode,
                headers: headers,
                bodyData: Data(body.utf8),
                latencyMs: latencyMs
            )
        }
    }

    public func send(_ request: NetworkRequest) async throws -> NetworkResponse {
        try await handler(request)
    }
}
