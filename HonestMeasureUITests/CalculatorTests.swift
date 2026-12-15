import XCTest

final class CalculatorTests: AppTestCase {
    @MainActor
    func testAddingFeetAndInches() {
        let app = launch()
        XCTAssertTrue(sees(app, "Type a size, then FEET or INCH."))
        snap("01-calculator-empty")

        type(app, "1", "2", "feet", "6", "frac-1-2")
        XCTAssertTrue(sees(app, "12′ 6 1/2″"))
        snap("02-calculator-typing")

        type(app, "add", "3", "feet", "4", "frac-3-4", "equals")
        XCTAssertTrue(sees(app, "15′ 11 1/4″"), "12′ 6 1/2″ + 3′ 4 3/4″ should come to 15′ 11 1/4″")
        XCTAssertTrue(reads(app, "alternates", "191 1/4″"), "The answer should also show in inches")
        XCTAssertTrue(reads(app, "sumLine", "12′ 6 1/2″ + 3′ 4 3/4″ ="))
        snap("03-calculator-answer")
    }

    @MainActor
    func testLengthTimesLengthIsAnArea() {
        let app = launch()
        type(app, "1", "4", "feet", "6", "multiply", "1", "1", "feet", "3", "equals")
        XCTAssertTrue(sees(app, "163.12 sq ft"))
        snap("04-calculator-area")
    }

    @MainActor
    func testASumThatMakesNoSenseSaysWhy() {
        let app = launch()
        type(app, "5", "feet", "add", "5", "equals")
        XCTAssertTrue(sees(app, "A length only adds to a length"))
        XCTAssertTrue(sees(app, "Press C to start again."))
        snap("05-calculator-error")
        type(app, "clear", "7", "inch")
        XCTAssertTrue(sees(app, "7″"))
    }

    @MainActor
    func testMetricKeys() {
        let app = launch(["-unitSystem", "metric"])
        type(app, "2", "4", "0", "0", "millimetres", "divide", "4", "equals")
        XCTAssertTrue(sees(app, "600 mm"))
        snap("06-calculator-metric")
        // The feet and inch keys are one press away.
        type(app, "swap", "2", "feet")
        XCTAssertTrue(sees(app, "2′"))
    }

    @MainActor
    func testTapeKeepsSumsAndGivesThemBack() {
        let app = launch(["-demo", "YES"])
        openTab(app, "Tape")
        XCTAssertTrue(sees(app, "Kitchen wall"))
        snap("07-tape")
        app.descendants(matching: .any).matching(identifier: "tapeLine").firstMatch.tap()
        XCTAssertTrue(sees(app, "15′ 11 1/4″"), "Tapping a line should put its answer on the calculator")
    }

    @MainActor
    func testEmptyTape() {
        let app = launch()
        openTab(app, "Tape")
        XCTAssertTrue(sees(app, "Nothing on the tape yet"))
        snap("08-tape-empty")
    }
}
