import XCTest

/// The places the app hands over to iOS: sharing, photos, the microphone and notifications.
final class SystemTests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func open(_ screen: String) {
        app.launchArguments = ["-screen", screen]
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No button \(id)", file: file, line: line)
        button.tap()
    }

    private func allow() {
        let button = springboard.buttons["Allow"].firstMatch
        if button.waitForExistence(timeout: 4) { button.tap() }
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private var shareSheet: XCUIElement {
        app.descendants(matching: .any).matching(identifier: "ActivityListView").firstMatch
    }

    /// The simulator can't send texts, so this is the share sheet fallback.
    func testTextingWithoutMessagesOpensTheShareSheet() {
        open("mission")
        tap("Text her")
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10))
        keep("text-fallback")
    }

    func testSaveACopyOpensTheShareSheet() {
        open("settings")
        let row = app.buttons["Save a copy of everything"]
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        if !row.isHittable { app.swipeUp() }
        row.tap()
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10))
        keep("export")
    }

    func testAddingAPhotoFromTheLibrary() {
        open("save")
        tap("Add a photo")
        if app.buttons["Choose from library"].waitForExistence(timeout: 2) { tap("Choose from library") }
        // The picker runs outside the app; its pictures show up as images.
        let picture = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(picture.waitForExistence(timeout: 15), "No photos in the picker")
        picture.tap()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 15))
        keep("photo")
    }

    func testRecordingAVoiceClip() {
        app.resetAuthorizationStatus(for: .microphone)
        open("save")
        tap("Voice clip")
        allow()
        tap("Start recording")
        Thread.sleep(forTimeInterval: 2)
        tap("Stop and keep it")
        XCTAssertTrue(app.buttons["Play voice clip"].waitForExistence(timeout: 8))
        keep("voice")
        tap("Play voice clip")
    }

    private func refuse() {
        let button = springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Don")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 6), "No permission question")
        button.tap()
    }

    private func expectIOSSettings() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10), "iOS Settings didn't open")
        settings.terminate()
    }

    func testRecorderCancelAndKeep() {
        app.resetAuthorizationStatus(for: .microphone)
        open("save")
        tap("Voice clip")
        allow()
        tap("Cancel")
        XCTAssertFalse(app.buttons["Play voice clip"].waitForExistence(timeout: 2), "Cancel kept a clip")
        tap("Voice clip")
        tap("Start recording")
        Thread.sleep(forTimeInterval: 1)
        tap("Cancel")
        XCTAssertFalse(app.buttons["Play voice clip"].waitForExistence(timeout: 2), "Cancel kept a clip")
    }

    /// Run on a fresh install, so iOS still has the question to ask.
    func testMicrophoneRefused() {
        app.resetAuthorizationStatus(for: .microphone)
        open("save")
        tap("Voice clip")
        refuse()
        tap("Open iOS Settings")
        expectIOSSettings()
    }

    /// iOS asks about notifications once per install, so this only runs when nothing has answered yet.
    /// Run it on its own after removing the app.
    func testZRemindersRefused() throws {
        open("remind")
        tap("Set it and remind me")
        let question = springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Don")).firstMatch
        try XCTSkipUnless(question.waitForExistence(timeout: 6), "Notifications were already answered on this install")
        question.tap()
        XCTAssertTrue(app.buttons["switch person"].waitForExistence(timeout: 8))
        tap("tab Settings")
        tap("Open iOS Settings")
        expectIOSSettings()
    }

    func testSettingAReminderAsksOnlyThen() {
        open("remind")
        XCTAssertFalse(springboard.buttons["Allow"].waitForExistence(timeout: 2), "Asked before being tapped")
        tap("Set it and remind me")
        allow()
        XCTAssertTrue(app.buttons["switch person"].waitForExistence(timeout: 8))
    }
}
