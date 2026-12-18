import XCTest

final class ShipScopeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDockedTabBarNonOverlapStickyNavAndAllScreens() {
        let app = XCUIApplication()
        app.launch()

        let crashesTab = app.buttons["tab.crashes"]
        XCTAssertTrue(crashesTab.waitForExistence(timeout: 5))
        XCTAssertTrue(crashesTab.isSelected)

        // Verify scroll container stays cleanly above the docked tab bar (no overlap)
        let initialScroll = app.scrollViews.firstMatch
        XCTAssertTrue(initialScroll.waitForExistence(timeout: 5))
        XCTAssertLessThanOrEqual(initialScroll.frame.maxY, crashesTab.frame.minY + 1.0)

        attachScreenshot(named: "01-crashes", from: app)

        let tabAssertions: [(id: String, navTitle: String, shot: String)] = [
            ("tab.network", "Network", "02-network"),
            ("tab.metrics", "Performance", "03-performance"),
            ("tab.audit", "Accessibility", "04-accessibility"),
            ("tab.settings", "Settings", "05-settings"),
            ("tab.crashes", "Crash Analyzer", "01-crashes-return")
        ]

        var previousTab = crashesTab
        for item in tabAssertions {
            let button = app.buttons[item.id]
            XCTAssertTrue(button.exists, "Missing tab button: \(item.id)")
            button.tap()
            XCTAssertTrue(button.isSelected, "Tab \(item.id) should be selected after tap")
            XCTAssertFalse(previousTab.isSelected, "Previous tab should be deselected")
            XCTAssertTrue(app.navigationBars[item.navTitle].waitForExistence(timeout: 5))
            attachScreenshot(named: item.shot, from: app)
            previousTab = button
        }

        // Scroll Accessibility view and verify sticky navigation title remains visible & above tab bar
        let auditTab = app.buttons["tab.audit"]
        auditTab.tap()
        let scrollView = app.scrollViews.firstMatch
        XCTAssertTrue(scrollView.waitForExistence(timeout: 5))
        scrollView.swipeUp()

        let a11yNavBar = app.navigationBars["Accessibility"]
        XCTAssertTrue(a11yNavBar.exists)
        XCTAssertTrue(a11yNavBar.staticTexts["Accessibility"].exists)
        XCTAssertLessThanOrEqual(scrollView.frame.maxY, auditTab.frame.minY + 1.0)
        attachScreenshot(named: "04-accessibility-scrolled", from: app)

        let contrastReadout = app.staticTexts["a11y.contrastRatio"]
        XCTAssertTrue(contrastReadout.waitForExistence(timeout: 5))

        app.buttons["tab.network"].tap()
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
        attachScreenshot(named: "06-crash-report", from: app)
    }

    @MainActor
    private func attachScreenshot(named name: String, from app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
