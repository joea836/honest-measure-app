import XCTest

/// Drives the real app on an iPhone simulator, and saves a screenshot of each state.
class AppTestCase: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "YES", "-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    /// Keeps a screenshot in the test results, and in SHOTS_DIR when the build server sets it.
    @MainActor
    func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let folder = ProcessInfo.processInfo.environment["SHOTS_DIR"] {
            // The small-phone run sets a prefix so its pictures sit beside the others.
            let prefix = ProcessInfo.processInfo.environment["SHOTS_PREFIX"] ?? ""
            let file = URL(fileURLWithPath: folder).appendingPathComponent(prefix + name + ".png")
            try? shot.pngRepresentation.write(to: file)
        }
    }

    /// Waits for anything on screen with this identifier.
    @MainActor
    func appears(_ app: XCUIApplication, _ identifier: String, timeout: TimeInterval = 10) -> Bool {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch.waitForExistence(timeout: timeout)
    }

    /// Waits for anything on screen that reads `text`, such as an answer on the display.
    @MainActor
    func sees(_ app: XCUIApplication, _ text: String, timeout: TimeInterval = 10) -> Bool {
        let match = NSPredicate(format: "label CONTAINS %@", text)
        return app.descendants(matching: .any).matching(match).firstMatch.waitForExistence(timeout: timeout)
    }

    /// Taps whatever on screen reads `text`, such as a row in a list.
    @MainActor
    func tap(_ app: XCUIApplication, _ text: String) {
        let match = NSPredicate(format: "label CONTAINS %@", text)
        let target = app.descendants(matching: .any).matching(match).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 10), "\(text) should be on screen")
        target.tap()
    }

    /// Waits for anything on screen with this identifier whose text contains `text`.
    @MainActor
    func reads(_ app: XCUIApplication, _ identifier: String, _ text: String, timeout: TimeInterval = 10) -> Bool {
        let match = NSPredicate(format: "identifier == %@ AND (label CONTAINS %@ OR value CONTAINS %@)", identifier, text, text)
        return app.descendants(matching: .any).matching(match).firstMatch.waitForExistence(timeout: timeout)
    }

    /// Presses keypad keys by name: "1", "feet", "frac-3-8", "add", "equals".
    @MainActor
    func type(_ app: XCUIApplication, _ keys: String...) {
        for key in keys {
            let button = app.buttons["key-" + key]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "The \(key) key should be on screen")
            button.tap()
        }
    }

    @MainActor
    func openTab(_ app: XCUIApplication, _ name: String) {
        let tab = app.tabBars.buttons[name]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "The \(name) tab should be there")
        tab.tap()
    }
}
