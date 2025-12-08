//
//  NetMonCompanionUITests.swift
//  NetMonCompanionUITests
//

import XCTest

final class NetMonCompanionUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testTabNavigation() throws {
        // Dashboard tab should be visible by default
        XCTAssertTrue(app.staticTexts["Dashboard"].exists || app.tabBars.buttons["Dashboard"].exists)

        // Navigate to Map tab
        let mapTab = app.tabBars.buttons["Map"]
        if mapTab.exists {
            mapTab.tap()
        }

        // Navigate to Tools tab
        let toolsTab = app.tabBars.buttons["Tools"]
        if toolsTab.exists {
            toolsTab.tap()
        }

        // Navigate back to Dashboard
        let dashboardTab = app.tabBars.buttons["Dashboard"]
        if dashboardTab.exists {
            dashboardTab.tap()
        }
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
