import XCTest

final class HomeScreen {
    private let app: XCUIApplication

    init(app: XCUIApplication) {
        self.app = app
    }

    var addCardButton: XCUIElement {
        app.buttons["Add Card"]
    }

    var homeTab: XCUIElement {
        app.tabBars.buttons["Home"]
    }

    var settingsTab: XCUIElement {
        app.tabBars.buttons["Settings"]
    }

    func assertLoaded() {
        XCTAssertTrue(addCardButton.waitForExistence(timeout: 10))
        XCTAssertTrue(homeTab.exists)
    }

    @discardableResult
    func openSettings() -> SettingsScreen {
        settingsTab.tap()
        return SettingsScreen(app: app)
    }
}
