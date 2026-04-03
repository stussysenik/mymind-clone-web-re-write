import XCTest

final class DiamondUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments.append("--ui-testing")
        app.launchEnvironment["DIAMOND_IN_MEMORY_STORE"] = "1"
        app.launchEnvironment["DIAMOND_UI_TEST_SEED"] = "1"
        app.launch()
    }

    func testHomeScreenSmoke() {
        let home = HomeScreen(app: app)
        home.assertLoaded()
    }

    func testCanOpenSettingsTab() {
        let home = HomeScreen(app: app)
        let settings = home.openSettings()
        settings.assertLoaded()
    }

    func testCanOpenSeededCardDetail() {
        let home = HomeScreen(app: app)
        let detail = home.openSeededPrimaryCard()
        detail.assertLoaded()
    }
}
