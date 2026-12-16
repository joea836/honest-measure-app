import XCTest

/// A slow tour of the whole app, for a screen recording. It buys the unlock through
/// Xcode's test App Store, so no money moves. Runs only when the build server asks for it.
final class WalkthroughTests: AppTestCase {
    /// A beat between steps, so a person watching the video can follow.
    private func pause(_ seconds: TimeInterval = 1.2) {
        Thread.sleep(forTimeInterval: seconds)
    }

    @MainActor
    private func open(_ app: XCUIApplication, job: String) {
        openTab(app, "Jobs")
        pause(0.8)
        let row = app.descendants(matching: .any).matching(identifier: "job-" + job).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The \(job) job should be in the list")
        row.tap()
        pause()
    }

    @MainActor
    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
        pause(0.8)
    }

    /// Presses the confirm button on the test App Store's sheet, wherever the system draws it.
    @MainActor
    private func confirmPurchase(_ app: XCUIApplication) -> Bool {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let labels = ["Purchase", "Buy", "Confirm", "Subscribe"]
        let deadline = Date().addingTimeInterval(25)
        while Date() < deadline {
            for place in [app, springboard] {
                for label in labels {
                    let button = place.buttons[label]
                    if button.exists && button.isHittable {
                        pause(1.5)
                        button.tap()
                        // Some versions follow with a "You're all set" note.
                        for done in ["OK", "Done"] {
                            for spot in [app, springboard] {
                                if spot.buttons[done].waitForExistence(timeout: 3) {
                                    pause()
                                    spot.buttons[done].tap()
                                }
                            }
                        }
                        return true
                    }
                }
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
        print("WALKTHROUGH: no purchase sheet found. App:\n\(app.debugDescription)\nSpringboard:\n\(springboard.debugDescription)")
        return false
    }

    @MainActor
    func testWalkthrough() throws {
        guard ProcessInfo.processInfo.environment["WALKTHROUGH"] == "1" else {
            throw XCTSkip("Only for the walkthrough video")
        }
        let app = launch(["-demo", "YES"])
        pause(2)

        // The calculator: feet, inches and fractions, added like a builder says them.
        type(app, "1", "2", "feet", "6", "frac-1-2")
        pause(0.6)
        type(app, "add", "3", "feet", "4", "frac-3-4")
        pause(0.6)
        type(app, "equals")
        XCTAssertTrue(sees(app, "15′ 11 1/4″"))
        pause(2.5)

        // The free job: a rafter from its run and the roof pitch, with the live drawing.
        open(app, job: "rightAngle")
        app.buttons["field-run"].tap()
        pause(0.6)
        type(app, "1", "2", "feet", "next", "next", "6")
        pause(0.6)
        type(app, "hide")
        XCTAssertTrue(reads(app, "answer-diagonal", "13′ 5″"))
        pause(3)
        back(app)

        // A paid job shows sample sizes until it is bought.
        open(app, job: "stairs")
        XCTAssertTrue(appears(app, "sampleNotice"))
        pause(2)
        app.buttons["field-totalRise"].tap()
        if !appears(app, "buyButton", timeout: 30) {
            let texts = app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label)
            print("WALKTHROUGH: no buy button. On screen: \(texts)")
        }
        XCTAssertTrue(appears(app, "buyButton", timeout: 2), "Tapping a size on a locked job should offer the unlock")
        pause(3)
        app.buttons["buyButton"].tap()
        // The virtual iPhone uses the app's pretend shop: Apple's own pay sheet
        // only appears on a real phone, so the unlock happens straight away.
        let bought = !appears(app, "buyButton", timeout: 4) || confirmPurchase(app)
        print(bought ? "WALKTHROUGH: unlocked through the pretend shop" : "WALKTHROUGH: the unlock did not finish")
        pause(2)

        // Unlocked: the stairs job takes real sizes.
        if bought, app.buttons["field-totalRise"].waitForExistence(timeout: 10) {
            XCTAssertFalse(appears(app, "sampleNotice", timeout: 3), "Once bought, the sample sizes should go")
            app.buttons["field-totalRise"].tap()
            pause(0.6)
            type(app, "9", "feet", "1", "frac-1-4", "hide")
            XCTAssertTrue(reads(app, "answer-risers", "15"))
            pause(3)
            app.swipeUp()
            pause(2)
            back(app)

            open(app, job: "concrete")
            app.buttons["field-length"].tap()
            pause(0.6)
            type(app, "1", "2", "feet", "next", "1", "0", "feet", "next", "4", "inch", "hide")
            XCTAssertTrue(reads(app, "answer-volume", "1.63 cu yd"))
            pause(3)
            back(app)

            openTab(app, "Jobs")
            pause(0.8)
            app.swipeUp()
            pause(1)
            tap(app, "Deck rail, long side")
            XCTAssertTrue(reads(app, "answer-count", "14"))
            pause(3)
            back(app)
        } else {
            // Close the sheet and carry on with the free parts.
            app.swipeDown()
            pause()
        }

        // The tape keeps every answer.
        openTab(app, "Tape")
        pause(3)

        // Settings, including Restore purchase.
        openTab(app, "Calculator")
        pause(0.8)
        app.buttons["settingsButton"].tap()
        pause(3)
        app.swipeUp()
        pause(2)
        app.buttons["settingsDone"].tap()
        pause(2)
    }
}
