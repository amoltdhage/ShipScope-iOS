import XCTest
@testable import ShipScopeCore

final class ContrastCalculatorTests: XCTestCase {
    func testBlackOnWhiteIs21To1() throws {
        let ratio = try XCTUnwrap(
            ContrastCalculator.contrastRatio(foregroundHex: "#000000", backgroundHex: "#FFFFFF")
        )
        XCTAssertEqual(ratio, 21.0, accuracy: 0.01)
        XCTAssertEqual(ContrastCalculator.verdict(ratio: ratio, isLargeText: false), .aaaNormal)
    }

    func test767676OnWhitePassesAANormal() throws {
        let ratio = try XCTUnwrap(
            ContrastCalculator.contrastRatio(foregroundHex: "#767676", backgroundHex: "#FFFFFF")
        )
        XCTAssertEqual(ratio, 4.54, accuracy: 0.02)
        XCTAssertEqual(ContrastCalculator.verdict(ratio: ratio, isLargeText: false), .aaNormal)
        XCTAssertEqual(ContrastCalculator.verdict(ratio: ratio, isLargeText: true), .aaaLarge)
    }

    func testCCCCCCOnWhiteFailsAA() throws {
        let ratio = try XCTUnwrap(
            ContrastCalculator.contrastRatio(foregroundHex: "#CCCCCC", backgroundHex: "#FFFFFF")
        )
        XCTAssertLessThan(ratio, 4.5)
        XCTAssertEqual(ContrastCalculator.verdict(ratio: ratio, isLargeText: false), .fail)
        XCTAssertEqual(ContrastCalculator.verdict(ratio: ratio, isLargeText: true), .fail)
    }

    func testInvalidHexReturnsNil() {
        XCTAssertNil(ContrastCalculator.contrastRatio(foregroundHex: "ZZZZZZ", backgroundHex: "#FFFFFF"))
    }

    func testShipScopeSelfAuditHasNoFailures() {
        let summary = AccessibilityAuditor.runSelfAudit()
        XCTAssertEqual(summary.failCount, 0)
        XCTAssertGreaterThanOrEqual(summary.passCount, 5)
    }
}
