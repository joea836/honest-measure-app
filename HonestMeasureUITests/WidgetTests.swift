import XCTest

/// The Home Screen and Lock Screen widgets, drawn inside the app on a test page,
/// and the links they open.
final class WidgetTests: AppTestCase {
    @MainActor
    func testWidgetsShowTheLastAnswer() {
        let app = launch(["-demo", "YES", "-previewWidget", "YES"])
        XCTAssertTrue(appears(app, "widget-small", timeout: 30))
        XCTAssertTrue(sees(app, "15′ 11 1/4″"), "The widget shows the newest answer on the tape")
        XCTAssertTrue(sees(app, "Kitchen wall"), "and its note")
        snap("50-widgets")
    }

    @MainActor
    func testWidgetsWithAnEmptyTape() {
        let app = launch(["-previewWidget", "YES"])
        XCTAssertTrue(appears(app, "widget-empty", timeout: 30))
        snap("51-widgets-empty")
    }

    /// The wide widget's job buttons, and a tap on the small one, open these links.
    @MainActor
    func testWidgetLinksOpenTheRightScreen() {
        let app = launch(["-proUnlocked", "YES"])
        XCTAssertTrue(app.buttons["key-equals"].waitForExistence(timeout: 10))
        app.open(URL(string: "honestmeasure://job/stairs")!)
        XCTAssertTrue(app.buttons["field-totalRise"].waitForExistence(timeout: 15), "The Stairs link opens the stairs job")
        snap("52-widget-link-stairs")
        app.open(URL(string: "honestmeasure://calculator")!)
        XCTAssertTrue(app.buttons["key-equals"].waitForExistence(timeout: 15), "The calculator link opens the calculator")
    }
}
