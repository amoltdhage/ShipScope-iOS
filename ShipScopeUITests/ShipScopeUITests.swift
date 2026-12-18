import XCTest

final class ShipScopeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchAndNavigateAllFiveTabsWithSelectionAndStickyNav() {
        let app = XCUIApplication()
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        let crashesTab = tabBar.buttons["Crashes"]
        XCTAssertTrue(crashesTab.isSelected)

        let tabAssertions: [(tab: String, navTitle: String)] = [
            ("Network", "Network"),
            ("Metrics", "Performance"),
            ("Audit", "Accessibility"),
            ("Settings", "Settings"),
            ("Crashes", "Crash Analyzer")
        ]

        var previousTab = crashesTab
        for item in tabAssertions {
            let button = tabBar.buttons[item.tab]
            XCTAssertTrue(button.exists, "Missing tab button: \(item.tab)")
            button.tap()
            XCTAssertTrue(button.isSelected, "Tab \(item.tab) should be selected after tap")
            XCTAssertFalse(previousTab.isSelected, "Previous tab should be deselected")
            XCTAssertTrue(app.navigationBars[item.navTitle].waitForExistence(timeout: 5))
            previousTab = button
        }

        // Scroll Accessibility view and verify sticky navigation title remains visible
        tabBar.buttons["Audit"].tap()
        let scrollView = app.scrollViews.firstMatch
        XCTAssertTrue(scrollView.waitForExistence(timeout: 5))
        scrollView.swipeUp()

        let a11yNavBar = app.navigationBars["Accessibility"]
        XCTAssertTrue(a11yNavBar.exists)
        XCTAssertTrue(a11yNavBar.staticTexts["Accessibility"].exists)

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
