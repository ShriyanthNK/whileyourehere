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
        app.launchArguments = ["-noOpening", "-now", day] + (reset ? ["-reset"] : [])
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
        tap("Skip")
        tap("Skip")
        tap("Mom")
        tap("Next")
        tap("Skip")
        noApplePopUp()
        tap("Flip my first card")
        makeFind("First one")
        XCTAssertTrue(app.buttons["Set it and remind me"].waitForExistence(timeout: 8))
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
        let toggle = app.switches["Nudge me before a card is due"]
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

    /// Says no on our screen, then makes finds two to four.
    private func sayNoAndReachTheFourthFind() throws {
        try firstFind()
        tap("Set it, no reminders")
        noApplePopUp()
        for (day, words) in [("2027-01-03", "Second one"), ("2027-01-10", "Third one")] {
            nextFind(day, words)
            // Apple's rating sheet can turn up after the third.
            let later = app.buttons["Not Now"].firstMatch
            if later.waitForExistence(timeout: 3) { later.tap() }
            XCTAssertFalse(app.staticTexts["Want a nudge?"].exists, "Asked before the fourth find")
        }
        nextFind("2027-01-17", "Fourth one")
        tap("Keep going with Mom")
        XCTAssertTrue(app.buttons["Remind me"].waitForExistence(timeout: 8), "No second ask")
        noApplePopUp()
    }

    func testNoThenYes() throws {
        try sayNoAndReachTheFourthFind()
        tap("Remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: true)
        expectReminders(on: true)
    }

    func testNoBothTimes() throws {
        try sayNoAndReachTheFourthFind()
        tap("No thanks")
        noApplePopUp()
        nextFind("2027-01-24", "Fifth one")
        XCTAssertTrue(app.buttons["switch person"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Remind me"].waitForExistence(timeout: 3), "Asked a third time")
        // Settings can still turn them on, and only then does Apple ask.
        expectReminders(on: false)
        app.switches["Nudge me before a card is due"].tap()
        noApplePopUp()
        tap("Remind me")
        try XCTSkipUnless(applePopUp.waitForExistence(timeout: 6), "Remove the app first")
        answerApple(allow: true)
    }
}
