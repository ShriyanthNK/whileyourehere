import XCTest

/// The paywall walked through by someone who hasn't paid.
final class PaywallTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String], reset: Bool = true) {
        app.launchArguments = ["-noOpening", "-free", "-fakeOffers"] + (reset ? ["-reset"] : []) + extra
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No button \(id)", file: file, line: line)
        button.tap()
    }

    private func expect(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.buttons[id].firstMatch.waitForExistence(timeout: 8), "Missing \(id)", file: file, line: line)
    }

    private func toFirstCard() {
        tap("Let’s go")
        tap("sample card")
        waitToTap(app.buttons["Next"])
        tap("Next")
        tap("23 to 29")
        tap("Nope")
        tap("Mom")
        tap("Next")
        tap("It feels awkward")
        tap("Flip my first card")
        tap("card 3")
        tap("I’m in")
    }

    func testBothPaywallsAndNotNow() {
        launch([])
        toFirstCard()
        // Nothing to pay for until they've flipped and chosen how to ask.
        XCTAssertFalse(app.buttons["Not now"].exists)
        tap("I’ll ask in person or later")
        expect("Start my 2 free weeks")
        tap("Not now")

        // Their card is still open, so now is when a nudge is worth asking about.
        XCTAssertTrue(app.staticTexts["Don’t let this one slip"].waitForExistence(timeout: 8))
        // A tap during the reminder drop only skips it.
        Thread.sleep(forTimeInterval: 4)
        tap("No thanks")
        XCTAssertFalse(app.buttons["I’ll ask in person or later"].exists)
        tap("We talked")
        tap("Put it on the fridge")
        tap("Done")
        expect("Start my 2 free weeks")
        tap("plan monthly")
        expect("Subscribe for $7.99 a month")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'free' OR label CONTAINS '$0'")).firstMatch.exists)
        tap("Not now")
        // Already asked once, so straight Home.
        expect("switch person")
        XCTAssertFalse(app.buttons["No thanks"].exists)
        // Reaching for another card and passing again is the one second ask.
        tap("Flip it")
        tap("Not now")
        tap("No thanks")
        tap("Flip it")
        tap("Not now")
        XCTAssertFalse(app.buttons["Remind me"].waitForExistence(timeout: 3), "Asked a third time")
    }

    func testLockedThingsAskAndSavedThingsStayOpen() {
        app.launchArguments = ["-screen", "home-mom", "-free", "-noOpening"]
        app.launch()
        tap("Flip it")
        expect("Start my 2 free weeks")
        tap("Not now")
        tap("switch person")
        tap("Add someone else")
        tap("Not now")
        tap("tab Collection")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'noodles'")).firstMatch.waitForExistence(timeout: 8))
    }

    func testPricesThatDoNotLoad() {
        app.launchArguments = ["-screen", "paywall", "-noOffers", "-noOpening"]
        app.launch()
        expect("Try again")
        tap("Not now")
    }
}
