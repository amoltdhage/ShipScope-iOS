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

        for label in ["Network", "Metrics", "Audit", "Settings", "Crashes"] {
            let button = tabBar.buttons[label]
            XCTAssertTrue(button.exists, "Missing tab button: \(label)")
            button.tap()
        }

        tabBar.buttons["Audit"].tap()
        let contrastReadout = app.staticTexts["a11y.contrastRatio"]
        XCTAssertTrue(contrastReadout.waitForExistence(timeout: 5))

        tabBar.buttons["Network"].tap()
        XCTAssertTrue(app.buttons["network.sendButton"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testAnalyzeSampleCrashFlow() {
        let app = XCUIApplication()
        app.launch()

        let analyzeButton = app.buttons["crash.analyzeButton"]
        XCTAssertTrue(analyzeButton.waitForExistence(timeout: 5))
        XCTAssertFalse(analyzeButton.isEnabled)

        let sampleButton = app.buttons["crash.sample.force-unwrap"]
        XCTAssertTrue(sampleButton.waitForExistence(timeout: 10))
        sampleButton.tap()

        let reportHeader = app.staticTexts["crash.reportHeader"]
        XCTAssertTrue(reportHeader.waitForExistence(timeout: 10))
        XCTAssertEqual(reportHeader.label, "ShopMate [4312]")
        XCTAssertTrue(app.navigationBars["ShopMate"].exists)
    }
}
