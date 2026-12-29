# Build prompt: Before I Knew You (V1)

You are building a complete iPhone app from this folder. Work on your own from start to finish. Don't stop to ask questions: when something isn't covered, pick the simplest option that fits, write it in `DECISIONS.md`, and keep going.

## The app in short

A playful phone app that gets people around 25 to actually talk to their parents. You pick a parent and a deck, tap a face-down card, and whatever flips is your mission. You ask your parent, tap "We talked", and what you found out goes up on Mom's fridge or Dad's garage wall.

Tagline: "You know them as mom and dad. Get to know them as people."

It should feel like a game: bright flat colors, chunky shapes, jokes in the copy. It should never feel like a wellness app or an interview.

## What's in this folder

| Path | What it is |
|---|---|
| `designs/*.png` | All 25 screens at 2x, numbered in the order a new person sees them. Your target. |
| `designs/source/*.html` | The code behind each picture. Read exact sizes, colors, spacing and copy from here. Ignore the `x-dc` and `support.js` parts. |
| `art/*.svg` | Every drawing in the app. Use these files. Don't redraw them or swap in emoji. |
| `art/AppIcon-1024.png` | The app icon. |
| `fonts/` | Baloo 2, Lilita One and Nunito, with their licenses. |
| `PRD.md` | The full product thinking. Read it once before you start. |
| `CLAUDE.md` | Short rules that hold in every session. |

If they disagree, this file wins, then `designs/`, then `PRD.md`.

## Not in V1

(Updated December 2026: V1 now has a subscription and paywall, see DECISIONS.md.) No sibling plan. No sharing image, friend streak rescue or parent-side features. No accounts, server, cloud sync, analytics or ads. No sound effects. No iPad layout, no Android. No cards that unlock follow-up cards. Don't leave buttons, "coming soon" labels or empty code for any of these.

## Tech

- Swift and SwiftUI, iOS 18 or later, iPhone only, portrait only, light appearance only.
- SwiftData for records. Photos and voice clips are files in Application Support, with only the file name saved in SwiftData. Turn on complete file protection for them.
- UserNotifications for local reminders, MessageUI for texting, PhotosUI for photos, AVFoundation for voice clips, StoreKit only for the review pop-up.
- Apple frameworks only, no packages.
- Hand-write a small `.xcodeproj` that uses Xcode's file-system-synchronized folders, so new files don't need project edits. If that gets stuck, use XcodeGen if it's already installed.
- Name the project and scheme `BeforeIKnewYou`. "Before I Knew You" is a working title, so keep the display name in one build setting and one Swift constant.
- Bundle ID: `com.shriyanth.whileyourehere`. Leave the signing team empty and make sure the simulator build works without it.
- Put the SVGs in the asset catalog with "preserve vector data" on. Register the fonts in Info.plist. Their real names are `Baloo2-Bold`, `Baloo2-ExtraBold`, `LilitaOne`, `Nunito-Bold` and `Nunito-ExtraBold`.
- Info.plist: plain reasons for camera and microphone. Add a privacy manifest that says no data is collected, no tracking, and lists the required-reason APIs you actually use.

Keep the rules (dealing, streaks, dates, seasons) in plain Swift types with no SwiftUI in them, so they can be tested. Inject the clock and the random source everywhere.

## Look

Two themes. A person's world decides the theme, not whether they're a mom or a dad.

| | Fridge | Garage |
|---|---|---|
| Background | `#8FD6CB` | `#FFC845` with `#DBA223` pegboard dots, 6 pt wide, every 26 pt |
| Ink | `#173B3D` | `#2B1A08` |
| Headings | Baloo 2 ExtraBold | Lilita One |
| Tab bar | White, selected tab `#FFC93F` | `#2B1A08`, selected tab `#FFC845` |
| Main button | `#FFC93F` with dark text | `#D8321F` with white text |
| Finds look like | Tilted paper notes | Tools on a wall with a white label |

Body text is Nunito Bold and ExtraBold. Decks: Love Story `#FF5B8D`, Before You Existed `#4AA3F0`, Dumb Decisions `#FFC93F` (white in the garage).

- Designs are drawn at 390 × 844. Adapt to other iPhones with real layout, not by scaling a picture. Check an iPhone SE size and a Pro Max size. Respect safe areas.
- Main buttons have a solid darker edge under them and sink 4 pt when pressed.
- The names, finds, dates and streaks in the designs are made-up examples. Never ship them as real data.
- Never leave one word alone on the last line of a heading. Numbers that change use fixed-width digits.
- Support Dynamic Type: text grows and screens scroll. Main buttons stay reachable.
- VoiceOver: every control has a label, decorative art is hidden, and a face-down card reads "Face-down card, 1 of 6".
- Touch targets are at least 44 pt, main buttons at least 56 pt.

## Screens

Build all 25. Numbers match the pictures.

1. **Welcome.** Goes to setup.
2. **Setup 1, age.** 13 to 17, 18 to 22, 23 to 29, 30 or older. One tap moves on.
3. **Setup 2, live with them.** Yep, Nope, Sometimes.
4. **Setup 3, who.** Mom, Dad, Both or Someone else, plus what they call each one. The "as a couple" switch shows only for Both. This question can't be skipped. Someone else asks for a name, a place for their finds, and she, he or they.
5. **Setup 4, what gets in the way.** Five answers.
6. **Ready.** Shows only the answers that changed something, one box each. If they skipped a question, leave its box out.
7. **Home, nothing up yet.**
8. **Pick a card.** Six face-down cards. Tapping one flips it into the mission, then "I'm in" slides up. `08-PickCard-flipped.png` shows the end of the flip.
9. **Your mission.** The card, what to say, Text her, It's awkward, We talked.
10. **It's awkward.** A sheet with help lines and the redraw.
11. **Sent. Now we wait.**
12. **What'd you find out?** Words, photo, voice clip, or skip.
13. **It's on the fridge!** (or "It's on the wall!"). The find lands and the season dots fill.
14. **When's the next one?** Only after the very first find.
15. **Home, fridge.**
16. **Home, garage.**
17. **Who are you playing with?** A sheet.
18. **Home with an open card.** That person's decks are locked. Everyone else's are not.
19. **Your mission in the garage theme.**
20. **Collection, fridge.** With deck filters.
21. **Collection, garage.**
22. **One find.** With Edit.
23. **Season done.**
24. **Settings.**
25. **Edit or add someone.** Same screen for both. Show she/he/they here for anyone who isn't Mom or Dad.

States with no picture. Build them in the same style:

- **Home after that person's card is done:** their panel says the next card is ready and their decks are open.
- **Home of the other people before the first find:** their cards come after the first person's.
- **Missed card** (a due date passed with nothing done at all): the panel says "Still got this one" with "See it". The streak label says "Paused at 3".
- **After two missed due dates in a row:** offer a slower pace once, with "Slow it down" and "Keep it as is".
- **Empty collection**, a filter with nothing in it, a deck with no cards left for this person, no camera or microphone permission, reminders blocked in iOS Settings (with a link there), a photo that fails to load, and very long names.

## Rules

### Everyone and seasons

- Each person has their own world, finds, dots and season. Every person has their own card, face down and ready to flip, and can have at most one open. Any number of people can have one open at once, and there is no pop-up or question about anyone else's. There is one streak across everyone.
- Until the very first find goes up, only the first person has a card. Then everyone's unlocks.
- After finishing a card, that person's next one is ready right away. Flipping while a card is open goes back to that card.
- The edge of the next person peeking in on Home shows a tiny face-down card when theirs is ready, a small dot when theirs is open, and nothing when they're done for now. VoiceOver says which.
- Season 1 is 4 cards with five dots. The first dot is filled by setup. Later seasons are 8 cards with nine dots, the first filled for finishing the season before. Dots never empty.
- Finishing a season shows screen 23. "Keep going" starts that person's next season. The other parent's button switches to them. "Someone new" opens screen 25. With one parent, leave out the other parent's button.
- The app opens on whoever's open card was flipped first, otherwise on the last person viewed.
- Swiping sideways on Home, or tapping the side strip, switches people. With one person, there is no strip and no trace of an empty spot. With three or more, swiping goes in order and wraps around.
- If someone in play has had no finished card for three card periods (3 weeks at weekly), their side strip says "quiet 3 weeks". Use the real number of weeks.
- Removing a person hides them and keeps their finds. Their finds still show in Collection under their name and in exports. Only their card closes, without hurting the streak.

### Dealing a card

- The person picks the deck. "Flip it" on Home picks an open deck for them.
- A deck locks for that person after it's used, until the other decks with cards left have been used.
- The six cards on screen are for show. When one is tapped, choose the card at random from the ones allowed, save it as the open card **first**, then animate. Closing the app mid-flip must never give a new card.
- Never repeat a card for the same person. The same card can come up for someone else.
- Filter by age group, living situation, the couple setting and whether the card fits that person.
- Levels are Light, Real and Deep, and stay hidden until the flip. Per person: their first two cards are never Deep, two Deep never come in a row, Season 1 has exactly one Deep card (third or fourth), and an 8-card season has 3 Light, 3 Real and 2 Deep in a mixed order.
- If the chosen deck can't meet the level rule, try the next closest level before showing an empty deck. "First two never Deep" always holds. "No two Deep in a row" holds unless only Deep cards are left.
- Thirty cards per person run out eventually, sooner with filters. If fewer cards are left than a season needs, make that person's last season exactly that long, with one extra dot at the front. When none are left, Home says "You've asked Mom everything we've got", the decks go away, there's no due date or reminder, the streak stays as it is, and switching or adding someone still works.
- If changing a setting removes cards mid-season, shorten the season to match. Never leave someone unable to finish.
- After someone's second card, the pick screen shows a small "Give me a deep one" button when a Deep card is allowed. There is never a button for an easier one.
- With a subscription or trial, redraws are unlimited. Without, one per calendar month across everyone. Only from the help sheet. A redrawn card sits out until the rest of its deck has come up. Its replacement is never Deep. A redraw doesn't count as finishing.

### The first card

Always Light, always works as one text. The "what gets in the way" answer picks which kind:

| Answer | First card |
|---|---|
| It feels awkward | Opener starts with "This app is making me ask" |
| I never know what to ask | Shows the exact words plus a follow-up |
| We're always busy | A question they can answer in one text, whenever |
| We don't talk much | The lightest one, with a warm-up text offered first |
| Nothing, or skipped | Any Light card |

First card path: Ready, Pick a card, mission, text, Sent, find out, it's up, then screen 14. Later cards skip screen 14.

### Texting

- "Text her" opens Apple's message sheet with the opener filled in. The person picks the recipient. Never ask for Contacts access.
- Show "Sent" only if the message sheet reports it was sent. If they cancel, stay on the mission.
- If the device can't send texts, open the share sheet, and stay on the mission afterward.
- "She answered!" goes to screen 12. "I'll come back" goes Home with the card still open.
- The app never reads replies, so never show a typing bubble or a made-up answer.

### Finishing a card

- "We talked" marks it done and updates the streak right away, before screen 12 loads. Closing the app there must not lose it.
- Skipping puts up a blank note with the date. They can fill it in later from Home or Collection.
- A find has a few words, and optionally more details, a photo and a voice clip. Show the few words on the note. Edit can add or change all of it.
- Show "Recording her? Ask if it's okay first." by the voice clip button. Voice clips go up to 5 minutes.
- "Send it" on screen 13 opens the message sheet with the thank-you text.

### Dates, pace and streak

- Paces: twice a week, weekly, every 2 weeks. Default weekly.
- A card is due at the end of the person's usual talk day. The first due date after setup is the next talk day at least 2 days away. After that, add 7 or 14 days. Twice a week uses the talk day and the day 3 days later. "It varies" counts from the day the last card was finished.
- Everyone shares one pace and one due day. Every card counts toward the current due date, so extra cards never bank weeks ahead. No due dates or countdowns on screen.
- One streak. The first card finished for a due date adds 1, no matter whose it is. More cards for that date fill their dots and go up, but don't add.
- If at least one card is done by the due date, nothing is late, and other open cards just wait. If none is, the streak pauses; finishing any card resumes it. Cards nobody flipped never count as missed. The streak never resets to zero.
- Offer a slower pace only after two due dates in a row with nothing done.
- Changing pace or day keeps the streak and moves the next due date.
- Use the phone's calendar and time zone. Handle midnight, daylight saving and travel without ever costing someone their streak.

### Reminders

- One reminder per due date, never one per person: two days before it's due at 6 pm, or one day before at twice a week. If that time has passed, use the due day at noon, or skip it.
- Cancel it as soon as any card for that date is done. If several cards are open, use one friendly line. Reschedule when pace, day or person changes.
- Copy names the parent and the card in a playful way, like "Mom's worst haircut? Go ask." Titles and lines vary; up to six are scheduled, one per due date, then they stop. For Deep cards, nothing about the topic, since it can show on a lock screen. Reminders are a nudge, never a gate.
- Ask for permission only when they tap "Set it and remind me" on screen 14, or turn reminders on in Settings. Never at launch.
- No guilt. Never "you missed", "don't forget your mom" or anything about time running out.

### Reviews

- Use Apple's `requestReview`. No screen or question of ours before it.
- First ask: when there are at least three finds and they tap Done and land back on Home.
- Never after a skipped card, a late card or a Deep card, and never on the day of screen 14. If the third find doesn't qualify, wait for the next one that does.
- After that, only at the end of a season, and at least 60 days apart.
- "Rate the app" in Settings opens the App Store page. It needs the App Store ID, which doesn't exist yet: keep it as one empty constant and hide the row until it's filled in.

### Settings and export

- Everything in the picture works, including changing setup answers later.
- "Save a copy of everything" makes one zip with a readable HTML page of all finds, the photos and clips, and a JSON file, then opens the share sheet. `NSFileCoordinator` with `.forUploading` can zip a folder without a package.

## Motion

Use the "Motion and feel" table in `PRD.md` for every time and haptic. The flip and the find going up are the two moments that matter, so spend your effort there.

- **Flip, 0.7 s:** the tapped card lifts and grows, the others fade back, it turns over in 3D with a little spring, and the medium haptic fires as it lands. Deep cards turn more slowly, 1.1 s.
- **Find going up, under 1.2 s:** it drops from slightly above, tilted and larger, and sticks. Soft haptic on contact, one burst of confetti, then the new dot fills.
- Nothing loops. Tapping during an animation finishes it at once. No animation blocks a tap.
- With Reduce Motion on, the flip is a quick fade, there's no confetti, and everything else stays still.

## The 30 cards

Write them yourself in `Cards.json`: 10 each for Before You Existed, Dumb Decisions and Love Story. Each deck has 4 Light, 4 Real and 2 Deep.

Fields: `id`, `deck`, `level`, `icon` (a file in `art/`), `mission`, `shortTitle`, `opener`, `followUp`, `warmUp`, `reminder`, `ages`, `needsInPerson`, `aboutCouple`, `worksByText`, `firstCardFor`. Use placeholders for the parent's name and for she, he or they, with verbs that agree.

What makes a good card:

- It asks for one specific story, not an opinion or a summary. "The worst haircut you ever had" works. "What was your childhood like?" doesn't.
- You can say the opener out loud to your actual mom without cringing. It's one or two short sentences and starts from something normal.
- The answer is likely to surprise their kid.
- Light cards are funny and quick. Real cards get at who they were. Deep cards are honest but never ambush anyone.
- The card fits any parent. No assumptions about marriage, divorce, money, religion, country, college, jobs, or a mom who cooks and a dad who fixes things.
- Don't bring up death, illness, abuse, affairs or regret about having kids.
- For ages 13 to 17, nothing about sex, drugs or drinking.
- In every deck, at least 7 cards work without the "as a couple" setting and at least 7 work by text. Love Story still works for a single parent: first crushes, terrible dates, a song, a friend they loved.
- Each "what gets in the way" answer has at least three Light first cards, one or more in each deck.
- In every deck, those first cards and at least one Deep card work for everyone: any age, any living situation, by text, and without the couple setting.
- No two cards ask nearly the same thing. Don't copy questions from other card decks or apps.

After writing them, reread the whole set as a 25-year-old who feels awkward about this, and rewrite the weakest ten. Then write `CARDS.md`, a plain list of all 30 with mission, opener and follow-up, so a person can read through and cut the bad ones.

## How to work

1. Read this file, `PRD.md`, and look at every picture in `designs/`.
2. Check the tools with `xcodebuild -version` and `xcrun simctl list devices`. If Xcode is missing, say so clearly and stop. That's the one thing you can't work around.
3. `git init` and commit after each step below. Push every commit to GitHub.
4. Project, fonts, colors, art and shared pieces: buttons, cards, notes, dots, tab bar, sheets.
5. Rules with unit tests, before any screen uses them.
6. The 30 cards, with a test that checks every count and field above.
7. Screens in the order a new person sees them, then the states with no picture.
8. Motion and haptics.
9. Reminders, texting, photos, voice clips, export, reviews.
10. Accessibility, small and large phones, edge cases.

In debug builds only, add launch arguments: `-screen <name>` opens any of the 25 screens with the example data from its design, `-now <date>` sets the clock, and `-reset` clears everything. Use these to take screenshots with `xcrun simctl io booted screenshot`, open each one next to its design, and fix what's different. Do this for all 25 screens, not a sample.

## Done means

- [ ] Builds with no errors and no warnings from this project's code.
- [ ] Unit tests pass for dealing, levels, deck locks, redraws, seasons, dots, streaks, due dates at every pace, time zones, reminders and review timing.
- [ ] A simulation test plays 500 random people through as many cards as they can get and never breaks a rule, crashes or gets stuck.
- [ ] A UI test goes from a fresh install through setup, first flip, "We talked", saving a find, picking a pace, and back Home.
- [ ] Closing the app at every step of that path and opening it again picks up in the right place with nothing lost.
- [ ] All 25 screens compared with their designs by screenshot, on a regular iPhone, an SE size and a Pro Max size.
- [ ] Running out of cards is handled for every mix of settings.
- [ ] Works with only Mom, only Dad, both, and someone else with a custom name.
- [ ] Checked at the largest text size and with Reduce Motion on.
- [ ] No example data, test buttons or placeholder text in a release build.
- [ ] `CARDS.md`, `DECISIONS.md` and a short `README.md` exist.

When you're done, report in plain words: what works, what you couldn't check in the simulator (haptics, sending a real text, the feel of the flip), anything unfinished, and what to do to run it on a real iPhone. Don't say something works unless you ran it.
