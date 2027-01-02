# Decisions

Choices the project files didn't cover, or where I departed from them. One line each.

## Where the app differs from a design
- Skipping "What'd you find out?" shows screen 13 quietly ("It counts.", blank note, dots, no confetti) instead of going straight Home, so finishing always gets its own moment.
- The "Flip it" and "See it" buttons on Home are 56 pt tall, not 48 as drawn, because main buttons must be at least 56.
- Home tightens its spacing on phones shorter than the design once the status bar and home bar are taken out.
- Note colors follow the order finds were made (first one pink); the pictures don't agree with each other on this.
- Deep finds get a small purple star magnet.

## Setup and Ready
- A skipped age is treated as safe for 13 to 17; a skipped "live with them" counts as not living together.
- "Nothing, I'm just curious" and a skipped obstacle both mean any Light first card.
- "Someone else" asks for name, pronoun and place on the same page; there's no design for it.
- Ready has its own one-line box text for the answers the design doesn't show.

## Cards and dealing
- The first-card rule applies to each person's first card.
- "It's awkward" adds "This app is making me ask." to the first opener; "never know what to ask" shows the follow-up too; "don't talk much" offers the warm-up text first.
- A deck stays locked until the others have been used; after a full round only the one just used stays locked.
- A deck holding only Deep cards that aren't allowed yet counts as empty for now.
- A pending redraw holds the open slot for that person, so switching can't dodge it.
- All 30 cards are open to all ages; two (both Real) are about the parents as a couple.
- The ten weakest cards were rewritten after drafting: dd-purchase, dd-friends, dd-gamble, by-poster, by-saturday, by-worried, ls-song, ls-friend, ls-lesson, ls-seen.
- One card says "your mom" or "your dad" when that's the name in use, "your parent" otherwise.

## Dates and streak
- Before screen 14, the talk day is Sunday and the pace is weekly.
- A card that was never flipped when its date passed rolls to the next date and pauses the streak; an open card keeps its date.
- A card is late only if the date has passed both where you are and where the date was set, so travel never costs a streak.
- The slower pace is offered once, ever.

## People and finds
- Removing Mom or Dad and adding them back restores their finds and used cards.
- Going back from "What'd you find out?" goes Home and leaves a blank note; on the very first find it goes to screen 14 first.
- Saving or backing out of Edit returns to the find, or closes it if the note is still blank.
- Return in "In a few words" closes the keyboard, and so does tapping empty space.
- A blank note older than the newest three keeps the fourth place on the fridge until it's filled in.
- Tapping a blank note opens it for filling in.
- The export groups finds by person, so two people with the same name stay separate.

## Tips and extras
- Swipe tip: "Swipe sideways to switch between them." on Home until tapped away or used.
- Redraw tip: "One redraw a month, shared by everyone." the first time the help sheet opens.
- Messages for camera or microphone off, photos that fail, and blocked reminders are written in the same voice; there's no design for them.

## Build
- The project file is hand-written with file-system-synchronized folders; XcodeGen wasn't needed.
- SwiftData keeps one record per person, per find and one for everything else, each holding encoded rules types.
- Debug builds have a few extra `-screen` names for states without a design (see `BeforeIKnewYou/App/Debug.swift`).
- With no talk day, due dates count days ("due in a week") instead of naming a weekday.
- Setup answers carry small pictures and wait a quarter second after a tap; setup pieces drop in once and nothing loops.
- The "who" step hangs from the top so picking someone never moves the choices, and the card pair is gone from it.
- Bottom sheets use the system sheet, so they slide and drag natively.
- Settings and the screens under it take the current person's place (teal fridge or yellow garage).
- The talk day is picked in our own sheet, not a system menu.
- Turning reminders on in Settings shows our "Want a nudge?" sheet before Apple's one-time pop-up.
- Pace buttons use two short lines.
- A second reminder ask: if they chose "Set it, no reminders", a small sheet with "Remind me" and "No thanks" shows once on Home after their third find (or the next one, if that day had a review ask). Without a plan it shows when they tap for another card and pass on the paywall. It's skipped if reminders are on or Apple's pop-up was already answered.
- The card screen says "No rush. It stays open until you’ve talked." unless the card is past due.
- The main action on Home is a full-width button above the tab bar; the card itself still taps. Remove (person) and Cancel (recorder) are small and up top.
- Opening animation "Wink and zoom": timings live in Opening/OpeningCard.swift. It plays once per fresh launch, is skipped from a reminder tap, and is a 0.2 s fade with Reduce Motion.
- The opening dives into whatever page the app restores, including a half-finished step, since closing must lose nothing.
- Pink cheeks show during the wink (an added touch; Opening.blush = 0 removes them).
- Entrance animations on the page underneath are skipped during the opening, so the page is complete when it shows.
- A reminder tap goes to the open card, or Home if none is picked.
- Reviews: Apple's pop-up only, after the second saved answer, after two untouched seconds on Home, at most once per app version. Never after a blank, late or Deep card, on either reminder-ask day, after the paywall, or after something failed.
- "Send feedback" and "Rate the app" sit together in Settings for everyone. Feedback is an email with the typed words and the app and iOS versions; with no Mail set up, the words and address can be copied. Failures offer "Tell us what happened", which opens the same screen.
- Shared season picture: "my mom", "my dad" or "someone close to me", pictures only unless chosen, no Deep words, no blank notes, no photos or clips, parent names swapped out of chosen words.
- One button stands out per screen; other choices are flat outlines (Mission, pace offer, season done) or plain text (Done on the it's-up screen until sent).
- Decks are hidden until the first find, and pop in the first time they can be picked.
- The smiley is one view (Design/SmileyFace.swift) with sunglasses on Dad's pages. It replaces the other face drawings, and the speech-bubble face on setup step 4. It glances (Sent), grins or nods (it's up), smiles calmly (It's awkward) and winks (season done).
- Nested rounded shapes use outer radius minus gap (Design/Corners.swift), with ConcentricRectangle on iOS 26 and later.
- Every font follows the text size setting; icons and card art are capped so they stay inside their shapes. The shared picture is the one fixed size, since it's an exported image.
- The tab bar sits 18 points above the bottom edge on home-indicator phones (10 on others) instead of 34.
- Home uses its tighter layout whenever the decks show and the screen is under 820 points tall, so the decks are not covered by the main button.
- "Reminder drop" plays only on the way from the first find to screen 14, over a picture of the page being left. Timings are in Core/DropTimeline.swift.
- The blue edge is flat behind the box and curls up 18 points toward the screen sides.
- If big text puts the box below the fold, the page scrolls so it lands in view. VoiceOver skips the drop; Reduce Motion gets a 0.2 s fade.
- On home-button phones screen 14 closes up (smaller cards and heading, shorter main button) so it fits without scrolling.
- Switching person slides their whole place in, the way you swiped (a fade with Reduce Motion).
- "Remove" and "Add a photo" use our own sheet. Apple's own screens stay where only Apple's will do: permission pop-ups, review, share, Messages, photo library, camera, keyboard.
- The couple switch names them ("Cards about Amma and Dad as a couple"). This replaces the designs' wording.
- One reminder per card stays; no follow-up.
- Tab and pace highlights glide to the choice. Switches can be slid or tapped.
- Each setup page arrives its own way: drop and rise, grow and slide from the sides, dealt tiles, flip-down answers.
- The app is called "While You’re Here" everywhere a person sees it. Folder, scheme and target names stay.
- Swiping only goes toward someone who peeks in from that side; it no longer wraps around.
- Opening your card ("See it") turns it over onto the page.
- Every button that moves to another page slides the old page away (Design/PageTurn.swift); tabs rise in under the bar; setup, person switches and the reminder drop keep their own.

## Everyone has their own card
- Replaces "one open card across everyone". One open card per person; flipping one never blocks another.
- A card counts toward the first due date that person hasn't done one for. The shared date only moves once it passes.
- "It varies": the date after a done one counts from the day its first card was finished.
- Changing pace keeps a date that already had its card done, so it can't earn the streak twice.
- Before the first find, other people's panel reads "Dad's cards come next / After your first one with Mom".
- Several open cards share one reminder: "A few cards are waiting. Any one of them counts." A tapped reminder opens Home on the card flipped first.
- The peeking edge shows a tiny face-down card (ready), a dot (open) or neither (the car stays on the fridge side).
- The switcher line now reads "Everyone has their own, and there's one streak."
- Saves from before keep their open card: it becomes that person's card.

## Eight places
- A place is a `World` case plus one `PlaceTheme` entry (colors, font, words, card back, find style, landing). The fridge and garage moved into the same system and keep their look.
- All eight were built in one go rather than stopping after garden and records, because the owner asked for the whole thing to be finished overnight.
- The main button stays pinned at the bottom on every place (the new pictures draw it inside the card), so one layout serves all eight and the fridge and garage don't move.
- New card backs are drawn in code from two theme colors; the fridge and garage keep their drawn art.
- Season's end and the shared picture use the place's dark shade for new places; fridge and garage stay purple.
- A find's number on a diner ticket, and which flower, shirt, cover, poster or lantern it gets, comes from the order it went up for that person.
- The app opening stays teal for everyone: it's the app's own face, not a person's place.
- "Nanna" picks no place of its own, because it means dad in Telugu. Family words that pick a place include a few in other languages (nani, abuela, thatha and so on). Matched as whole words only.
- "Someone else" in setup no longer asks for a place; editing a person shows one place row, and adding shows the picker.
- Someone removed and added back keeps the place they had.
- Added a "Privacy" row in Settings that reads offline, because Apple expects the policy inside the app. New wording, not from the designs.
- The app’s name is While You’re Here (confirmed 2026-12-27). Older docs that say Before I Knew You mean the same app.
- Season finished keeps each new place’s own dark color; the fridge and garage stay purple (confirmed 2026-12-27).
- Edit and add person have a "Skip love story cards" switch, off by default. It hides that deck for that person, and takes back a waiting Love Story card without using the redraw. Finds already saved stay.
- Dad’s face has the same round eyes as every other face, not the flat bars in the card art (asked for on 2026-12-27).
- On the card picking screen the six cards are dealt in from below, and one winks and wiggles every couple of seconds. With Reduce Motion they are simply there and stay still.
- Once the opener has been texted, “See it” and a tapped reminder go back to the waiting screen. The back button there still shows the card.
- After the opener has been texted, the card’s button reads “Text him again” (or her, them).
- The app never uses he or she for a person. It uses their name, or “them”, so a wrong guess can’t misgender anyone; the pronoun choice is gone. This replaces the wording in the designs.
- 53 cards were added, with six new decks: Food Stories, First Jobs, Growing Up, At My Age, When I Was Little and Right Now. The deck buttons on Home slide sideways.
- Adding someone who isn’t Mom or Dad asks “Who are they to you?”. Parents get every card; grandparents, aunts and uncles skip parent-only ones; brothers, sisters and friends get only cards anyone can answer. Older saves are guessed from the name.
- No more than the last two decks used are locked, so most of the nine stay open.
- The App Store name is “While You’re Here: Family”, because the shorter one was taken. The name on the phone stays While You’re Here.
- Every deck holds 25 cards (225 total).
- Redraw stays in the deck until all its cards have been shown, then moves to a deck with a new one.
- Phones under 700 points tall (iPhone SE) get tighter sizes; two notes on Home instead of three, no drawing on a warm-up card.
- Subscription in V1: one free card in total; $39.99 a year with a 2-week trial, $7.99 a month; StoreKit 2 only; Family Sharing off.
- The first card has a link "I'll ask in person or later", which shows the first paywall and then goes Home.
- After the first answer the paywall shows on the way out, and the pace screen waits for the next visit.
- The monthly redraw stays free on the first card: a painful question is never behind money.
- Without a plan there is no "slow down" offer, and only a card already open gets a reminder.
- A plan Apple can't be asked about is trusted for 7 days past its date; a cancelled one ends on its date.
- Each new deck has one light, textable first card per obstacle, like the older decks.
- No free setup dot: Season 1 shows four dots, and the "Setup counts" line is gone (the user read it as a bug).
- The garage background is a pale yellow with faint pegs, not the design's mustard: it was hard to read on.
- Siblings and friends skip cards that assume a generation gap or an unknown childhood (`notFor` in Cards.json), see "Back Then" in place of "Before You Existed", and lose "from before you came along" on the paywall.
- A find with a photo shows it, framed, wherever the card's drawing would be.
- Flip whenever: the next card opens as soon as one is finished, and every card counts toward the current due date, so extras never bank weeks.
- Due pills and "Due Sunday" lines are gone; only "Still got this one" stays for a card left past its date.
- A redrawn card is marked "back" once its deck has no other non-Deep card waiting; the one just redrawn always waits for the next round.
- A paid redraw doesn't use up the free monthly one.
- The paywall lists "Every card, whenever you want" and "Unlimited redraws" in place of the two older lines.
- Older lines here about "next card tomorrow", due labels and one redraw a month for everyone are replaced by the four above.
- Up to six nudges are scheduled, one per due date, each worded differently; the last says it's the last.
- Without a plan, after the free card, there's no "flip a card" nudge, since it would only lead to the paywall.
- Home shows "Nudges are off" once something is saved; closing it keeps it closed.
- The ready page shows each answer as "You said" with our reply under "So".
- Redraw sits on the card screen above "We talked", not inside "It's awkward".
- The reminder drop buzzes twice and holds before it moves down, about 3 seconds in all; a tap still skips it.
- Without a plan the nudge question comes when the first paywall is closed, with no pace to pick.
- Without a plan, two follow-ups go out 3 and 14 days after the answer; they're blunter than the no-guilt rule (user's choice) and open the plans.
- The nudge page shows who it's about and the real notification first, then only the choices that apply.
- An open card has its own nudges: the next evening, the talk day, a week later, then quiet.
- The sample card has a page of its own after the first one, and Next appears only once it is flipped, so it isn't passed by (user asked for its own page).
- The sample card asks "When you were my age, how did you think your life would go?" (user asked for the best question).
- A redraw puts the deck locks back as they were before the flip, so the card sent back doesn't use up its deck.
- The nudge page shows what they just found (or the waiting card), the real next reminders with when they land, and the talk day. Pace lives only in Settings.
- Launches completely free: one switch (AppInfo.freeForEveryone) unlocks everything, hides the plan rows and never calls StoreKit. The paid code and its tests stay for later.
