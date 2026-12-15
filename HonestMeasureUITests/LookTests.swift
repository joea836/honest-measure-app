import XCTest

final class LookTests: AppTestCase {
    @MainActor
    func testSettings() {
        let app = launch()
        app.buttons["settingsButton"].tap()
        XCTAssertTrue(sees(app, "Round fractions to"))
        snap("30-settings")
        app.buttons["settingsDone"].tap()
        XCTAssertTrue(app.buttons["key-equals"].waitForExistence(timeout: 10))
    }

    /// The same screens with the daylight look, for reading in full sun.
    @MainActor
    func testDaylightScreens() {
        let app = launch(["-appearance", "light", "-proUnlocked", "YES", "-demo", "YES"])
        type(app, "1", "2", "feet", "6", "frac-3-8", "add", "3", "feet", "4", "equals")
        XCTAssertTrue(sees(app, "15′ 10 3/8″"))
        snap("31-daylight-calculator")
        openTab(app, "Jobs")
        XCTAssertTrue(sees(app, "Back door steps"))
        snap("32-daylight-jobs")
        tap(app, "Back door steps")
        XCTAssertTrue(reads(app, "answer-risers", "15"))
        snap("33-daylight-stairs")
    }
}
