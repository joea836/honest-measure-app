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

    /// Clean, finished screens for the App Store page: each saved example job, opened and not scrolled.
    @MainActor
    func testStoreScreens() {
        let app = launch(["-proUnlocked", "YES", "-demo", "YES"])
        type(app, "1", "2", "feet", "6", "frac-1-2", "add", "3", "feet", "4", "frac-3-4", "equals")
        XCTAssertTrue(sees(app, "15′ 11 1/4″"))
        snap("40-store-calculator")

        openTab(app, "Jobs")
        XCTAssertTrue(sees(app, "Back door steps"))
        // The saved jobs sit below the five kinds of job, so bring them all onto the screen.
        app.swipeUp()
        let jobs = [
            ("Back door steps", "answer-risers", "41-store-stairs"),
            ("Deck rail, long side", "answer-count", "42-store-spacing"),
            ("Garage slab", "answer-volume", "43-store-concrete"),
            ("Shed roof", "answer-diagonal", "44-store-rafter"),
        ]
        for (name, answer, shot) in jobs {
            tap(app, name)
            XCTAssertTrue(appears(app, answer), "\(name) should open with its answers")
            snap(shot)
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(sees(app, "Back door steps"))
        }

        openTab(app, "Tape")
        XCTAssertTrue(sees(app, "Kitchen wall"))
        snap("45-store-tape")
    }
}
