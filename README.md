# Before I Knew You

A small iPhone game that gets you to ask your parents about their life before you. SwiftUI, iOS 18 or later. No accounts, no network, no third-party packages.

## Run it on your iPhone
1. Open `BeforeIKnewYou.xcodeproj` in Xcode.
2. Select the BeforeIKnewYou target, then Signing & Capabilities, and pick your team (a free Apple ID works).
3. Plug in the phone, choose it at the top of the window, and press Run.
4. First time only: on the phone, turn on Developer Mode (Settings, Privacy & Security) and trust your developer profile if asked.

With a free Apple ID the app stops opening after 7 days; run it from Xcode again to renew it.

## Test
```
xcodebuild test -scheme BeforeIKnewYou -destination "platform=iOS Simulator,name=iPhone 17e"
```

## Debug launch arguments
- `-screen <name>` opens a screen with the design's example data (names are in `App/Debug.swift`). Nothing is saved.
- `-now 2026-12-24` sets the clock.
- `-reset` erases everything saved.

## Where things are
- `BeforeIKnewYou/Core` rules: dealing, seasons, streaks, dates. No SwiftUI, fully tested.
- `BeforeIKnewYou/Screens` and `Design` the interface.
- `BeforeIKnewYou/Data` and `Services` storage, export, reminders, texting, voice clips, haptics.
- `BeforeIKnewYou/Resources/Cards.json` the 30 cards; `CARDS.md` is the readable list.
- `DECISIONS.md` choices the spec didn't cover.

## Before the App Store
- Put the App Store ID in `App/AppInfo.swift` to show "Rate the app".
- The name is a working title: change `APP_DISPLAY_NAME` in the build settings and `AppInfo.name`.
