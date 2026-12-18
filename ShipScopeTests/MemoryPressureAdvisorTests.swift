import XCTest
@testable import ShipScopeCore

final class MemoryPressureAdvisorTests: XCTestCase {
    func testCriticalBelow50MB() {
        let guidance = MemoryPressureAdvisor.evaluate(residentMB: 180, availableMB: 42)
        XCTAssertEqual(guidance.level, .critical)
        XCTAssertTrue(guidance.message.contains("Jetsam"))
    }

    func testElevatedBelow200MB() {
        let guidance = MemoryPressureAdvisor.evaluate(residentMB: 120, availableMB: 140)
        XCTAssertEqual(guidance.level, .elevated)
        XCTAssertTrue(guidance.message.contains("didReceiveMemoryWarning"))
    }

    func testWatchAbove70PercentOfBudget() {
        let guidance = MemoryPressureAdvisor.evaluate(residentMB: 800, availableMB: 250)
        XCTAssertEqual(guidance.level, .watch)
        XCTAssertTrue(guidance.message.contains("70%"))
    }

    func testHealthyWhenHeadroomIsComfortable() {
        let guidance = MemoryPressureAdvisor.evaluate(residentMB: 96, availableMB: 900)
        XCTAssertEqual(guidance.level, .healthy)
    }
}
