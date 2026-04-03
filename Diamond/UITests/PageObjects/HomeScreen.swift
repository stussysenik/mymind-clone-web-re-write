import XCTest

final class HomeScreen {
    private static let seededPrimaryCardID = "00000000-0000-0000-0000-000000000101"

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

    var seededPrimaryCard: XCUIElement {
        app.buttons["card-\(Self.seededPrimaryCardID)"]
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

    @discardableResult
    func openSeededPrimaryCard() -> CardDetailScreen {
        XCTAssertTrue(seededPrimaryCard.waitForExistence(timeout: 10))
        seededPrimaryCard.tap()
        return CardDetailScreen(app: app)
    }
}
