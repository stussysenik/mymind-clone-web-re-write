import XCTest

final class CardDetailScreen {
    private let app: XCUIApplication

    init(app: XCUIApplication) {
        self.app = app
    }

    var titleNavigationBar: XCUIElement {
        app.navigationBars["Designing Local Intelligence"]
    }

    var titleField: XCUIElement {
        app.textFields["detail-title-field"]
    }

    func assertLoaded() {
        XCTAssertTrue(titleNavigationBar.waitForExistence(timeout: 10))
        XCTAssertTrue(titleField.exists)
    }
}
