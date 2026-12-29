import XCTest

final class ScreenTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No button \(id)", file: file, line: line)
        button.tap()
    }

    private func setUpWith(who: String, name: String? = nil) {
        app.launchArguments = ["-noOpening", "-reset", "-paid"]
        app.launch()
        tap("Let’s go")
        tap("sample card")
        waitToTap(app.buttons["Next"])
        tap("Next")
        tap("Skip")
        tap("Skip")
        tap(who)
        if let name {
            let field = app.textFields["Their name"]
            field.tap()
            field.typeText(name + "\n")
            tap("Parent or step-parent")
        }
        tap("Next")
        tap("Skip")
        tap("Flip my first card")
        tap("card 1")
        tap("I’m in")
        tap("We talked")
        tap("Skip, put up a blank note")
        tap("Done")
        // A tap during the reminder drop only skips it.
        Thread.sleep(forTimeInterval: 4)
        tap("Set it, no reminders")
        // A touch while the reminder page is still dropping in only finishes the drop.
        let again = app.buttons["Set it, no reminders"]
        if !again.waitForNonExistence(timeout: 2) { again.tap() }
    }

    /// One person means no side strip.
    private func expectOnly(_ name: String) {
        XCTAssertTrue(app.buttons["switch person"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["switch person"].label.contains(name))
        XCTAssertFalse(app.buttons["side strip"].exists)
    }

    func testOnlyMom() {
        setUpWith(who: "Mom")
        expectOnly("Mom")
    }

    func testOnlyDad() {
        setUpWith(who: "Dad")
        expectOnly("Dad")
    }

    func testSomeoneElseWithTheirOwnName() {
        setUpWith(who: "Someone else", name: "Amma")
        expectOnly("Amma")
    }

    func testEmptyFilter() {
        app.launchArguments = ["-screen", "coll-filter"]
        app.launch()
        tap("filter Love Story")
        XCTAssertTrue(app.staticTexts["Nothing from this deck yet"].waitForExistence(timeout: 8)
                      || app.otherElements["Nothing from this deck yet"].exists)
        tap("Show all")
        XCTAssertTrue(app.buttons["find"].firstMatch.waitForExistence(timeout: 8))
    }

    /// VoiceOver descriptions and touch target sizes, screen by screen.
    func testAccessibilityAudit() throws {
        let screens = ["welcome", "card", "setup1", "setup3", "setup4", "ready", "home-empty", "pick", "mission", "help",
                       "sent", "save", "itsup", "remind", "home-mom", "home-dad", "switch", "home-open", "coll-mom",
                       "coll-dad", "onefind", "season-done", "settings", "edit-person", "pace-offer"]
        var problems: [String] = []
        // The picker, and Home in every place that came after the fridge and garage.
        let places = ["garden", "backyard", "records", "oldRoom", "campsite", "diner"]
        let runs = screens.map { [$0] } + [["picker"]] + places.map { ["home-mom", "-place", $0] }
        for run in runs {
            let screen = run.joined(separator: " ")
            app.launchArguments = ["-screen"] + run
            app.launch()
            Thread.sleep(forTimeInterval: 1.5)
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion]) { issue in
                // Plain containers and the season dots can't be tapped, so their size and name don't matter.
                if issue.element.map({ $0.elementType == .other }) ?? true { return true }
                problems.append("\(screen): \(issue.compactDescription) — \(issue.element?.debugDescription.prefix(160) ?? "?")")
                return true
            }
        }
        XCTAssertTrue(problems.isEmpty, "\n" + problems.joined(separator: "\n"))
    }
}
