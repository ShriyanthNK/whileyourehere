import XCTest

final class FlowTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(reset: Bool) {
        app.launchArguments = ["-noOpening", "-paid"] + (reset ? ["-reset"] : [])
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No button \(id)", file: file, line: line)
        button.tap()
    }

    private func expect(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "Missing \(element)", file: file, line: line)
    }

    /// Kills the app and opens it again, then checks it came back to the same place.
    private func reopen(at element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        expect(element, file: file, line: line)
        // Writing happens before the screen changes; give the system a moment to flush.
        Thread.sleep(forTimeInterval: 0.5)
        app.terminate()
        launch(reset: false)
        expect(element, file: file, line: line)
    }

    private func walkThrough(reopening: Bool) {
        func stop(_ element: XCUIElement, line: UInt = #line) {
            if reopening { reopen(at: element, line: line) } else { expect(element, line: line) }
        }
        launch(reset: true)

        stop(app.buttons["Let’s go"])
        tap("Let’s go")
        stop(app.buttons["sample card"])
        tap("sample card")
        waitToTap(app.buttons["Next"])
        tap("Next")
        stop(app.buttons["23 to 29"])
        tap("23 to 29")
        stop(app.buttons["Nope"])
        tap("Nope")
        stop(app.buttons["Both"])
        tap("Both")
        tap("Next")
        stop(app.buttons["It feels awkward"])
        tap("It feels awkward")
        stop(app.buttons["Flip my first card"])
        tap("Flip my first card")

        stop(app.buttons["card 3"])
        tap("card 3")
        // Killed mid flip: the card was saved first, so the mission comes back.
        if reopening {
            Thread.sleep(forTimeInterval: 0.3)
            app.terminate()
            launch(reset: false)
        } else {
            tap("I’m in")
        }

        stop(app.buttons["We talked"])
        tap("We talked")
        // A growing text field can show up as either kind.
        let words = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'In a few words' AND (elementType == %d OR elementType == %d)",
            XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue)).firstMatch
        expect(words)
        words.tap()
        words.typeText("Cut her own bangs")
        if reopening {
            Thread.sleep(forTimeInterval: 0.5)
            app.terminate()
            launch(reset: false)
            expect(app.buttons["Put it on the fridge"])
            XCTAssertEqual(words.value as? String, "Cut her own bangs")
        }
        tap("Put it on the fridge")

        stop(app.buttons["Done"])
        tap("Done")
        stop(app.buttons["Set it, no reminders"])
        // A tap during the reminder drop only skips it.
        Thread.sleep(forTimeInterval: 4)
        tap("Sun")
        tap("Set it, no reminders")

        stop(app.buttons["switch person"])
        expect(app.buttons["Flip it"])
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Cut her own bangs")).firstMatch.exists,
                      "The find is on the fridge")
    }

    func testFreshInstallToHome() {
        walkThrough(reopening: false)
    }

    func testClosingAtEveryStepLosesNothing() {
        walkThrough(reopening: true)
    }
}
