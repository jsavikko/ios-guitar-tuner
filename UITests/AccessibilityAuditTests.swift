import XCTest

/// Automated accessibility audit (milestone 4a task 7): runs Xcode's `performAccessibilityAudit()` on each screen at the
/// default text size and at the largest accessibility size, in light and dark. Manual checks stay in docs/ACCESSIBILITY.md.
final class AccessibilityAuditTests: XCTestCase {
    private func launch(contentSize: String? = nil, dark: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-inMemory", "-demoHz", "82.43"]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        if dark { app.launchArguments += ["-AppleInterfaceStyle", "Dark"] }
        app.launch()
        return app
    }

    private let variants: [(name: String, size: String?, dark: Bool)] = [
        ("default light", nil, false),
        ("default dark", nil, true),
        ("AX5 light", "UICTContentSizeCategoryAccessibilityXXXL", false),
        ("AX5 dark", "UICTContentSizeCategoryAccessibilityXXXL", true),
    ]

    func testTunerPageAudit() throws {
        for v in variants {
            let app = launch(contentSize: v.size, dark: v.dark)
            XCTAssertTrue(app.buttons["My instruments"].waitForExistence(timeout: 5), v.name)
            try app.performAccessibilityAudit()
            app.terminate()
        }
    }

    func testMyInstrumentsAudit() throws {
        for v in variants {
            let app = launch(contentSize: v.size, dark: v.dark)
            app.buttons["My instruments"].tap()
            XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5), v.name)
            try app.performAccessibilityAudit()
            app.terminate()
        }
    }

    func testSettingsAudit() throws {
        for v in variants {
            let app = launch(contentSize: v.size, dark: v.dark)
            app.buttons["Tuner settings"].tap()
            XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5), v.name)
            try app.performAccessibilityAudit()
            app.terminate()
        }
    }

    func testAddPageAudit() throws {
        let app = launch()
        for _ in 0..<2 { app.swipeLeft() }   // Guitar, Guitalele, then the Add page
        XCTAssertTrue(app.buttons["Browse instruments"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit()
    }
}
