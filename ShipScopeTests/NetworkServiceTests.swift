import XCTest
@testable import ShipScopeCore

final class NetworkServiceTests: XCTestCase {
    func testMock500MapsToServerErrorFamily() async throws {
        let service = MockNetworkService.stubbed(
            statusCode: 500,
            body: "{\"error\":\"upstream timeout\"}"
        )
        let request = NetworkRequest(urlString: "https://api.example.com/health")
        let response = try await service.send(request)

        XCTAssertEqual(response.statusCode, 500)
        XCTAssertEqual(response.statusFamily, .serverError)
        XCTAssertEqual(response.statusFamily.rawValue, "ServerError")
        XCTAssertTrue(response.prettyPrintedBody.contains("\"error\""))
    }

    func testHistoryCapsAt50AndEvictsOldest() {
        var store = RequestHistoryStore(capacity: 50)
        for index in 1...55 {
            let req = NetworkRequest(urlString: "https://example.com/\(index)")
            let res = NetworkResponse(
                request: req,
                statusCode: 200,
                headers: [:],
                bodyData: Data(),
                latencyMs: Double(index)
            )
            store.record(res)
        }

        XCTAssertEqual(store.entries.count, 50)
        XCTAssertEqual(store.entries.first?.request.urlString, "https://example.com/55")
        XCTAssertEqual(store.entries.last?.request.urlString, "https://example.com/6")

        store.clear()
        XCTAssertTrue(store.entries.isEmpty)
    }

    func testCurlEquivalentForPostIncludesMethodURLAndContentType() {
        let request = NetworkRequest(
            method: .post,
            urlString: "https://jsonplaceholder.typicode.com/posts",
            headers: [HTTPHeaderField(name: "Authorization", value: "Bearer abc")],
            body: "{\"title\":\"shipscope\"}"
        )

        let curl = request.curlEquivalent()
        XCTAssertTrue(curl.contains("curl -X POST"))
        XCTAssertTrue(curl.contains("https://jsonplaceholder.typicode.com/posts"))
        XCTAssertTrue(curl.contains("Content-Type: application/json"))
        XCTAssertTrue(curl.contains("Authorization: Bearer abc"))
        XCTAssertTrue(curl.contains("-d '{\"title\":\"shipscope\"}'"))
    }

    func testURLSessionRejectsMissingScheme() async {
        let service = URLSessionNetworkService()
        let badRequest = NetworkRequest(urlString: "not-a-valid-url")
        do {
            _ = try await service.send(badRequest)
            XCTFail("Expected invalidURL error")
        } catch let error as NetworkInspectorError {
            XCTAssertEqual(error, .invalidURL("not-a-valid-url"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
