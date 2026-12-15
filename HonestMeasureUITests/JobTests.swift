import XCTest

final class JobTests: AppTestCase {
    @MainActor
    private func open(_ app: XCUIApplication, job: String) {
        openTab(app, "Jobs")
        let row = app.descendants(matching: .any).matching(identifier: "job-" + job).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The \(job) job should be in the list")
        row.tap()
    }

    @MainActor
    func testJobsList() {
        let app = launch(["-demo", "YES"])
        openTab(app, "Jobs")
        XCTAssertTrue(sees(app, "Right angle and rafter"))
        XCTAssertTrue(sees(app, "Back door steps"))
        snap("10-jobs")
    }

    /// The free job: a rafter from its run and the roof pitch.
    @MainActor
    func testRafterFromRunAndPitch() {
        let app = launch()
        open(app, job: "rightAngle")
        XCTAssertTrue(reads(app, "prompt", "Type any two"))
        snap("11-rafter-empty")

        app.buttons["field-run"].tap()
        type(app, "1", "2", "feet", "next", "next", "6")
        snap("12-rafter-typing")
        type(app, "hide")
        XCTAssertTrue(reads(app, "answer-diagonal", "13′ 5″"), "12′ of run at 6 in 12 is a 13′ 5″ rafter")
        XCTAssertTrue(reads(app, "answer-rise", "6′ 0″"))
        XCTAssertTrue(reads(app, "answer-angle", "26.6°"))
        snap("13-rafter-answer")
    }

    /// A paid job shows sample sizes until the app is bought, then takes the user's own.
    @MainActor
    func testLockedJobOffersTheUnlock() {
        let app = launch()
        open(app, job: "stairs")
        XCTAssertTrue(appears(app, "sampleNotice"))
        XCTAssertTrue(reads(app, "answer-risers", "15"))
        snap("14-stairs-sample")

        app.buttons["field-totalRise"].tap()
        XCTAssertTrue(appears(app, "buyButton"), "Tapping a size on a locked job should offer the unlock")
        snap("15-unlock")

        app.buttons["buyButton"].tap()
        XCTAssertTrue(app.buttons["field-totalRise"].waitForExistence(timeout: 10))
        XCTAssertFalse(appears(app, "sampleNotice", timeout: 2), "Once bought, the sample sizes should go")
    }

    @MainActor
    func testStairsWithOwnSizes() {
        let app = launch(["-proUnlocked", "YES"])
        open(app, job: "stairs")
        app.buttons["field-totalRise"].tap()
        type(app, "9", "feet", "1", "frac-1-4", "hide")
        XCTAssertTrue(reads(app, "answer-risers", "15"))
        XCTAssertTrue(reads(app, "answer-totalRun", "11′ 8″"))
        XCTAssertTrue(appears(app, "marks"))
        snap("16-stairs")

        app.buttons["saveJob"].tap()
        let save = app.alerts.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        XCTAssertTrue(sees(app, "Saved. Find it under Jobs."))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(sees(app, "Stairs"), "The saved job should be listed")
        snap("17-jobs-saved")
    }

    @MainActor
    func testEveryPaidJobSolvesItsSample() {
        let app = launch(["-proUnlocked", "YES", "-demo", "YES"])
        openTab(app, "Jobs")
        // The saved spacing job opens with its sizes in place.
        XCTAssertTrue(sees(app, "Deck rail, long side"))
        app.staticTexts["Deck rail, long side"].tap()
        XCTAssertTrue(reads(app, "answer-count", "14"))
        XCTAssertTrue(reads(app, "answer-gap", "3 11/16″"))
        snap("18-spacing")
        app.navigationBars.buttons.firstMatch.tap()

        open(app, job: "concrete")
        app.buttons["field-length"].tap()
        type(app, "1", "2", "feet", "next", "1", "0", "feet", "next", "4", "inch", "hide")
        XCTAssertTrue(reads(app, "answer-volume", "1.63 cu yd"))
        snap("19-concrete")
        app.navigationBars.buttons.firstMatch.tap()

        open(app, job: "area")
        app.buttons["field-length"].tap()
        type(app, "1", "4", "feet", "6", "next", "1", "1", "feet", "3", "hide")
        XCTAssertTrue(reads(app, "answer-area", "163.12 sq ft"))
        XCTAssertTrue(reads(app, "answer-sheets", "6"))
        snap("20-area")
    }
}
