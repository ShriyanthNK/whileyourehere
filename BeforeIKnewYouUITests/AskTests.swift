import XCTest

/// The two times we ask about reminders, walked through for real across several days.
/// iOS only asks once per install, so remove the app before each one. Otherwise they skip.
final class AskTests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ day: String, reset: Bool = false) {
        app.terminate()
        app.launchArguments = ["-noOpening", "-paid", "-now", day] + (reset ? ["-reset"] : [])
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No button \(id)", file: file, line: line)
        button.tap()
    }

    private var applePopUp: XCUIElement { springboard.buttons["Allow"] }

    private func noApplePopUp(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(applePopUp.waitForExistence(timeout: 2), "Apple's pop-up showed", file: file, line: line)
    }

    private func answerApple(allow: Bool) {
        XCTAssertTrue(applePopUp.waitForExistence(timeout: 8), "No pop-up from Apple")
        if allow {
            applePopUp.tap()
        } else {
            springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Don")).firstMatch.tap()
        }
    }

    /// Picks a card, says we talked, writes it down and lands on the "it's up" screen.
    private func makeFind(_ words: String) {
        tap("card 3")
        tap("I’m in")
        tap("We talked")
        // A growing text field can show up as either kind.
        let typed = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'In a few words' AND (elementType == %d OR elementType == %d)",
            XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue)).firstMatch
        XCTAssertTrue(typed.waitForExistence(timeout: 8))
        typed.tap()
        typed.typeText(words + "\n")
        tap("Put it on the fridge")
        tap("Done")
    }

    /// From a fresh install to the screen after the first find.
    private func firstFind() throws {
        launch("2026-12-27", reset: true)
        tap("Let’s go")
        tap("sample card")
        waitToTap(app.buttons["Next"])
        tap("Next")
        tap("Skip")
        tap("Skip")
        tap("Mom")
        tap("Next")
        tap("Skip")
        noApplePopUp()
        tap("Flip my first card")
        makeFind("First one")
        XCTAssertTrue(app.buttons["Set it and remind me"].waitForExistence(timeout: 8))
        // A tap during the reminder drop only skips it.
        Thread.sleep(forTimeInterval: 4)
        noApplePopUp()
    }

    /// One more find on a later day, ending on Home.
    private func nextFind(_ day: String, _ words: String) {
        launch(day)
        tap("Flip it")
        makeFind(words)
    }

    /// Reminder on or off, as Settings shows it.
    private func expectReminders(on: Bool, file: StaticString = #filePath, line: UInt = #line) {
        tap("tab Settings")
        let toggle = app.switches["Send me a nudge"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 8), file: file, line: line)
        XCTAssertEqual(toggle.value as? String, on ? "1" : "0", file: file, line: line)
    }

    func testYesThenAllow() throws {
        try firstFind()
        tap("Set it and remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: true)
        expectReminders(on: true)
    }

    func testYesThenRefuse() throws {
        try firstFind()
        tap("Set it and remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: false)
        expectReminders(on: false)
        XCTAssertTrue(app.buttons["Open iOS Settings"].waitForExistence(timeout: 8))
    }

    /// Says no on our screen, then makes finds two and three.
    private func sayNoAndReachTheThirdFind() throws {
        try firstFind()
        tap("Set it, no reminders")
        noApplePopUp()
        for (day, words) in [("2027-01-03", "Second one")] {
            nextFind(day, words)
            // Apple's rating sheet can turn up after the second.
            let later = app.buttons["Not Now"].firstMatch
            if later.waitForExistence(timeout: 3) { later.tap() }
            XCTAssertFalse(app.staticTexts["Want a nudge?"].exists, "Asked before the third find")
        }
        nextFind("2027-01-10", "Third one")
        XCTAssertTrue(app.buttons["Remind me"].waitForExistence(timeout: 8), "No second ask")
        noApplePopUp()
    }

    func testNoThenYes() throws {
        try sayNoAndReachTheThirdFind()
        tap("Remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: true)
        expectReminders(on: true)
    }

    func testNoBothTimes() throws {
        try sayNoAndReachTheThirdFind()
        tap("No thanks")
        noApplePopUp()
        nextFind("2027-01-17", "Fourth one")
        tap("Keep going with Mom")
        XCTAssertTrue(app.buttons["switch person"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Remind me"].waitForExistence(timeout: 3), "Asked a third time")
        // Settings can still turn them on, and only then does Apple ask.
        expectReminders(on: false)
        app.switches["Send me a nudge"].tap()
        noApplePopUp()
        tap("Remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: true)
    }
}

final class ReminderDropTests: XCTestCase {
    /// A tap during the drop jumps to the end, and that tap presses nothing underneath.
    func testATapSkipsTheDropWithoutPressingAnything() {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "drop", "-noOpening"]
        app.launch()
        // As soon as screen 14 is underneath, the drop is running. Tap where "Set it, no reminders" will be.
        XCTAssertTrue(app.staticTexts["Keep hearing Mom’s stories"].waitForExistence(timeout: 8))
        let began = Date.now
        Thread.sleep(forTimeInterval: 0.2)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.91)).tap()
        XCTAssertLessThan(Date.now.timeIntervalSince(began), 1.6, "The tap has to land while the drop is playing")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "after-tap"
        shot.lifetime = .keepAlways
        add(shot)
        Thread.sleep(forTimeInterval: 2.0)
        XCTAssertTrue(app.staticTexts["Keep hearing Mom’s stories"].exists)
        // And the page is live afterwards: the same button now works.
        let link = app.buttons["Set it, no reminders"]
        link.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["tab Home"].waitForExistence(timeout: 5))
    }
}
