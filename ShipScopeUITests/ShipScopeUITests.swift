import XCTest

final class ShipScopeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchAndNavigateAllFiveTabs() {
        let app = XCUIApplication()
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        for label in ["Network", "Performance", "Accessibility", "Settings", "Crash Analyzer"] {
            let button = tabBar.buttons[label]
            XCTAssertTrue(button.exists, "Missing tab button: \(label)")
            button.tap()
        }
    }

    @MainActor
    func testAnalyzeSampleCrashFlow() {
        let app = XCUIApplication()
        app.launch()

        let sampleButton = app.buttons["crash.sample.force-unwrap"]
        XCTAssertTrue(sampleButton.waitForExistence(timeout: 10))
        sampleButton.tap()

        let reportHeader = app.staticTexts["crash.reportHeader"]
        XCTAssertTrue(reportHeader.waitForExistence(timeout: 10))
        XCTAssertEqual(reportHeader.label, "ShopMate [4312]")
        XCTAssertTrue(app.navigationBars["ShopMate"].exists)
    }
}
