import XCTest

/// Taps every control in the app and checks that it did what it says.
final class ButtonTests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    // MARK: Helpers

    private func open(_ screen: String) {
        app.terminate()
        app.launchArguments = ["-screen", screen]
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ OR label == %@", id, id)).firstMatch
    }

    private func see(_ id: String, _ why: String = "", file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForExistence(timeout: 6), "Expected \(id). \(why)", file: file, line: line)
    }

    private func gone(_ id: String, _ why: String = "", file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForNonExistence(timeout: 6), "\(id) is still there. \(why)", file: file, line: line)
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        guard button.waitForExistence(timeout: 6) else {
            XCTFail("No button \(id)", file: file, line: line)
            return
        }
        for _ in 0..<3 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func dismissShareSheet() {
        let sheet = element("ActivityListView")
        XCTAssertTrue(sheet.waitForExistence(timeout: 10), "No share sheet")
        let close = app.buttons["header.closeButton"].firstMatch
        if close.waitForExistence(timeout: 2) { close.tap() } else { app.swipeDown(velocity: .fast) }
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 8), "Share sheet didn't close")
    }

    // MARK: Setup

    func testSetupButtons() {
        app.launchArguments = ["-noOpening", "-reset", "-paid"]
        app.launch()
        tap("Let’s go")
        tap("Back"); see("Let’s go")
        tap("Let’s go")
        tap("sample card"); waitToTap(app.buttons["Next"]); tap("Next")
        see("How old are you?")
        tap("Back"); tap("sample card"); waitToTap(app.buttons["Next"]); tap("Next")
        for age in ["13 to 17", "18 to 22", "23 to 29", "30 or older"] {
            tap(age); see("Do you live with them?"); tap("Back"); see("How old are you?")
        }
        tap("Skip"); see("Do you live with them?")
        for living in ["Yep", "Nope", "Sometimes"] {
            tap(living); see("Who do you want to get to know?"); tap("Back")
        }
        tap("Skip"); see("Who do you want to get to know?")
        XCTAssertFalse(app.buttons["Next"].isEnabled, "Next before choosing anyone")
        tap("Mom"); see("Call Mom")
        tap("Dad"); see("Call Dad")
        tap("Both"); see("Include cards about Mom and Dad as a couple")
        let couple = app.switches["Include cards about Mom and Dad as a couple"]
        let before = couple.value as? String
        couple.tap()
        XCTAssertNotEqual(couple.value as? String, before, "Couple switch didn't flip")
        tap("Someone else"); see("Their name")
        XCTAssertFalse(app.buttons["Next"].isEnabled, "Next with no name")
        for choice in ["Parent or step-parent", "Grandparent, aunt, uncle", "Friend or other", "Brother or sister"] {
            tap(choice)
            XCTAssertTrue(app.buttons[choice].isSelected, "\(choice) not selected")
        }
        tap("Mom")
        tap("Next"); see("What gets in the way?")
        tap("Back"); see("Who do you want to get to know?")
        tap("Next")
        for obstacle in ["It feels awkward", "I never know what to ask", "We’re always busy",
                         "We don’t talk much", "Nothing, I’m just curious"] {
            tap(obstacle); see("Flip my first card"); tap("Back")
        }
        tap("Skip"); see("Flip my first card")
        Thread.sleep(forTimeInterval: 1.5)
        tap("Back"); see("What gets in the way?")
        tap("Skip")
        tap("Flip my first card"); see("card 1")
        tap("Close"); see("switch person")
        tap("Flip it"); see("card 1")
    }

    // MARK: Home and tabs

    func testHomeButtons() {
        open("home-mom")
        tap("switch person"); see("Who are you playing with?")
        tap("person Dad"); gone("Who are you playing with?"); see("On Dad’s wall")
        tap("side strip"); see("On Mom’s fridge")
        app.swipeLeft(); see("On Dad’s wall", "swipe")
        app.swipeRight(); see("On Mom’s fridge", "swipe back")
        for deck in ["Love Story", "Before You Existed", "Dumb Decisions"] {
            tap(deck); see("card 1"); tap("Close"); see("switch person")
        }
        tap("Flip it"); see("card 1"); tap("Close")
        let note = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Crashed grandpa")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        note.tap(); see("Edit")
        tap("Back"); see("switch person")
        tap("tab Collection"); see("filter All")
        tap("tab Settings"); see("Your people")
        tap("tab Home"); see("switch person")

        open("home-dad")
        let tool = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Fired in a day")).firstMatch
        XCTAssertTrue(tool.waitForExistence(timeout: 5))
        tool.tap(); see("Edit")

        open("home-open")
        tap("See it"); see("We talked")
        tap("Back to home"); see("See it")
        let blank = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Blank note")).firstMatch
        XCTAssertTrue(blank.waitForExistence(timeout: 5), "No blank note")
        blank.tap(); see("In a few words")

        // Mom's card is open; Dad still has his own to flip.
        open("other-open")
        tap("Flip it"); see("card 1"); tap("Close"); see("switch person")
        tap("side strip"); tap("See it"); see("We talked"); see("Text Mom")

        open("pace-offer")
        tap("Slow it down"); gone("Keep it as is")
        tap("tab Settings"); XCTAssertTrue(app.buttons["Every 2 weeks"].isSelected, "Pace didn't slow")
        open("pace-offer")
        tap("Keep it as is"); gone("Slow it down")
        tap("tab Settings"); XCTAssertTrue(app.buttons["Weekly"].isSelected, "Pace changed")

        open("tip-swipe")
        tap("tip"); gone("tip")

        open("nobody")
        tap("Add someone"); see("What do you call them?")
        tap("Back"); see("Nobody here yet")
        tap("tab Collection"); tap("tab Settings"); tap("Add someone"); see("What do you call them?")
    }

    // MARK: Places

    func testChangingPlaceFromHome() {
        open("home-mom")
        tap("Change place"); see("Pick a place for Mom")
        tap("The garden"); tap("Back"); see("On Mom’s fridge")
        tap("Change place"); tap("The garden"); tap("place done"); see("Mom’s garden")
        tap("tab Collection"); tap("tab Home"); see("Mom’s garden")
    }

    // MARK: Card loop

    func testPickAndMissionButtons() {
        open("pick")
        tap("deep"); XCTAssertTrue(app.buttons["deep"].isSelected)
        tap("deep"); XCTAssertFalse(app.buttons["deep"].isSelected)
        for i in 1...6 {
            open("pick")
            tap("card \(i)"); tap("I’m in"); see("We talked", "card \(i)")
        }

        open("mission")
        tap("It’s awkward"); see("If it gets weird")
        tap("Close"); gone("If it gets weird")
        tap("It’s awkward")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        gone("If it gets weird", "tap outside")
        // With a plan there's no limit, so go several times running.
        for round in 1...3 {
            tap("Redraw"); see("card 1")
            tap("card 2"); tap("I’m in"); see("We talked", "redraw \(round)")
        }
        tap("Text Mom"); dismissShareSheet(); see("We talked")
        tap("We talked"); see("In a few words")

        open("mission-dad")
        tap("Text Dad"); dismissShareSheet()
        tap("We talked"); see("Put it on the wall")

        open("sent")
        tap("Back"); see("We talked")
        open("sent")
        tap("I’ll come back"); see("See it")
        open("sent")
        tap("Mom answered!"); see("In a few words")
    }

    func testWarmUpText() {
        open("mission-warmup")
        tap("Text the warm-up"); dismissShareSheet(); see("We talked")
    }

    // MARK: Saving a find

    func testFirstFindButtons() {
        // Back out of the very first find: the pace question still has to come.
        open("save")
        tap("Back"); see("Set it, no reminders", "Back on the first find skipped the pace screen")

        open("save-empty")
        tap("Skip, put up a blank note"); see("It counts.")
        tap("Done"); see("Set it, no reminders")

        open("save")
        tap("Put it on the fridge"); see("Send it")
        tap("Send it"); dismissShareSheet()
        tap("Done"); see("Set it, no reminders")
        // A tap during the reminder drop only skips it.
        Thread.sleep(forTimeInterval: 4)
        for day in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun", "It varies"] {
            let button = app.buttons[day].firstMatch
            button.tap()
            XCTAssertTrue(button.isSelected, day)
        }
        tap("Set it, no reminders"); see("switch person")
    }

    func testKeyboardGoesAway() {
        open("save")
        let field = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'In a few words' AND (elementType == %d OR elementType == %d)",
            XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue)).firstMatch
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "Return leaves the keyboard up")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "It already counts")).firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "Tapping outside leaves it up")
    }

    // MARK: Collection and one find

    func testCollectionButtons() {
        open("coll-mom")
        for chip in ["filter Dumb Decisions", "filter Love Story", "filter Before You Existed", "filter All"] {
            tap(chip); XCTAssertTrue(app.buttons[chip].isSelected, chip)
        }
        tap("switch person"); tap("person Dad"); see("switch person")
        XCTAssertTrue(app.buttons["switch person"].label.contains("Dad"))
        tap("switch person"); tap("Add someone else"); see("What do you call them?")
        tap("Back"); see("filter All")

        open("coll-mom")
        tap("find"); see("Edit")
        tap("Play voice clip")
        tap("Back"); see("filter All")
        tap("find"); tap("Edit"); see("In a few words")
        tap("Save"); see("Edit", "Save after editing should land back on the find")
        tap("Edit"); tap("Back"); see("Edit", "Back from editing should land back on the find")
        tap("Edit")
        tap("Remove voice clip"); gone("Remove voice clip")

        open("coll-mom")
        app.buttons.matching(identifier: "find").element(boundBy: 1).tap()
        tap("Edit"); tap("Remove photo"); gone("Remove photo")

        open("coll-filter")
        tap("filter Love Story"); tap("Show all"); see("find")
    }

    // MARK: Season done

    func testSeasonDoneButtons() {
        open("season-done")
        tap("Keep going with Mom"); see("On Mom’s fridge")
        open("season-done")
        tap("Dad’s turn"); see("On Dad’s wall")
        open("season-done")
        tap("Someone new"); see("What do you call them?")
        open("season-done-last")
        tap("Back home"); see("switch person")
    }

    // MARK: Settings

    /// The simulator has no Mail, so this is the copy-and-send way.
    func testFeedback() {
        open("settings")
        for _ in 0..<4 where !app.buttons["Send feedback"].isHittable { app.swipeUp() }
        see("Rate the app")
        tap("Send feedback"); see("What should we fix or add?")
        XCTAssertFalse(app.buttons["Copy message"].isEnabled, "Copy with nothing typed")
        app.textViews.firstMatch.tap()
        app.textViews.firstMatch.typeText("More cards")
        XCTAssertTrue(app.buttons["Copy message"].isEnabled, "Copy stayed off")
        tap("Copy message"); see("Copied")
        tap("Copy address")
        tap("Close"); gone("What should we fix or add?")
    }

    func testSettingsButtons() {
        open("settings")
        tap("edit Mom"); see("Edit Mom")
        tap("Back"); see("Your people")
        tap("edit Dad"); see("Edit Dad")
        tap("place row"); tap("The fridge"); tap("place done"); see("Edit Dad")
        tap("Save"); see("Your people")
        XCTAssertTrue(app.buttons["edit Dad"].label.contains("fridge"), "Place didn't save")
        tap("edit Mom"); tap("Remove Mom")
        let confirm = app.sheets.buttons["Remove Mom"].firstMatch
        if confirm.waitForExistence(timeout: 3) { confirm.tap() } else { app.buttons.matching(identifier: "Remove Mom").element(boundBy: 1).tap() }
        see("Your people"); gone("edit Mom")

        // Adding her back, then someone new.
        tap("Add someone")
        tap("Mom"); tap("Next"); tap("place done"); see("switch person")
        tap("tab Settings"); see("edit Mom")
        tap("Add someone")
        XCTAssertFalse(app.buttons["Next"].isEnabled, "Next with no name")
        let name = app.textFields.firstMatch
        name.tap(); name.typeText("Linda\n")
        tap("Brother or sister"); tap("Next"); tap("The garage"); tap("place done")
        see("On Linda’s wall")

        open("settings")
        for pace in ["Twice a week", "Every 2 weeks", "Weekly"] {
            tap(pace); XCTAssertTrue(app.buttons[pace].isSelected, pace)
        }
        for toggle in ["Send me a nudge", "Cards about Mom and Dad as a couple"] {
            let control = app.switches[toggle]
            let before = control.value as? String
            control.tap()
            // Turning reminders on for the first time goes through our own sheet, then Apple's pop-up.
            if app.buttons["Remind me"].waitForExistence(timeout: 1) { app.buttons["Remind me"].tap() }
            let allow = springboard.buttons["Allow"]
            if allow.waitForExistence(timeout: 2) { allow.tap() }
            XCTAssertNotEqual(control.value as? String, before, "\(toggle) didn't flip")
        }
        for (tile, day) in [("Mon", "Monday"), ("It varies", "It varies"), ("Sat", "Saturday")] {
            tap("Day we usually talk")
            tap(tile)
            XCTAssertTrue(app.buttons["Day we usually talk"].label.contains(day), day)
        }
        tap("Your setup answers"); see("How old are you?")
        for answer in ["30 or older", "Sometimes", "We’re always busy"] {
            tap(answer); XCTAssertTrue(app.buttons[answer].isSelected, answer)
        }
        tap("Save"); see("Your people")
        tap("Your setup answers"); tap("Back"); see("Your people")
        tap("Save a copy of everything"); dismissShareSheet()
    }
}

extension XCTestCase {
    /// Next on the first card page slides in a moment after the flip.
    func waitToTap(_ button: XCUIElement) {
        let ready = expectation(for: NSPredicate(format: "exists == true AND hittable == true"), evaluatedWith: button)
        wait(for: [ready], timeout: 8)
    }
}
