import XCTest

final class SettingsScreen {
    private let app: XCUIApplication

    init(app: XCUIApplication) {
        self.app = app
    }

    var title: XCUIElement {
        app.navigationBars["Settings"]
    }

    var preferredBackendLabel: XCUIElement {
        app.staticTexts["Preferred Backend"]
    }

    func assertLoaded() {
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertTrue(preferredBackendLabel.exists)
    }
}
