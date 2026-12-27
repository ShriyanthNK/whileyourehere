# Before I Knew You PRD


**You know them as mom and dad. Get to know them as people.**

Before I Knew You is a phone app that gives you face-down cards at a pace you choose. Each card is a small mission to do with a parent, and everything you find out goes up in that parent’s world, like a note on Mom’s fridge or a tool on Dad’s garage wall.

## Problem

People get taught how to handle friendships and dating, but not how to know their parents. Many notice this in their twenties, once they’ve moved out and see their parents getting older. They want to ask, but it feels awkward and there’s always next week.

## Who it’s for

- **Main user:** young adults around 25 who have moved out and talk to their parents mostly by phone.
- **Also works for:** anyone 13 or older, including people still living at home.
- **The parent:** never needs the app. They only get normal calls, texts and visits from their kid.

## How V1 works

Everything in V1 is free, works for one person alone, and needs no account.

### Onboarding

Four taps, typing optional, under 20 seconds, then straight to the first card:

1. **How old are you?** Pick an age group.
2. **Do you live with them?** Yes, no or sometimes.
3. **Who do you want to get to know?** Mom, dad, both or someone else. People can type what they really call them, and the whole app uses that name. Picking both adds one tap: include cards about them as a couple?
4. **What gets in the way?** One tap. The answer decides how the first card works.

Age and living situation only filter which cards show up. The app never states a guess about someone’s life. If someone skips a question, the app uses a safe default.

| What gets in the way | What the first card does |
| --- | --- |
| It feels awkward | One text, with “This app is making me ask” built in |
| I never know what to ask | Gives the exact words to say, plus a follow-up |
| We’re always busy | One text they can answer whenever |
| We don’t talk much | The lightest card, with a warm-up text first |
| Nothing, I’m just curious | Any Light card |

### The first day

The goal is one real answer from a parent before the app asks for anything else.

1. A screen shows what their answers changed, like “Your first card is one text. No call needed.”
2. They flip their first card.
3. They send it as a text. A waiting screen holds their place until the parent answers.
4. The answer goes up on the fridge or the garage wall.
5. Only then do they pick how often they want a card and which day they usually talk, and choose whether to get reminders. The phone’s permission pop-up shows only if they say yes.

### Onboarding rules

- Every question has to change something they can see. If it doesn’t, cut it.
- Every question can be skipped except who it’s about.
- Questions that don’t apply never show. The “as a couple” switch only appears if they pick both parents.
- The dots show the real number of steps, and nothing gets added at the end.
- Going back keeps every answer. Closing the app picks up at the same step.
- All answers can be changed later in Settings.
- Camera and microphone permission is asked for the first time someone adds a photo or voice clip.
- There’s no tutorial. A one-line tip shows the first time someone reaches swiping between parents or the monthly redraw.
- Returning people never see setup again. There’s no sign-in because V1 has no accounts.
- Track who finishes the first card, not just who finishes setup.

These draw on two reels, from [agenticmatt](https://www.instagram.com/reel/DdHbmYkJkw3/) and [freddy.apps](https://www.instagram.com/reel/DcJ5k51pqhz/).

### The card loop

1. Pick a parent, then a deck.
2. Tap one face-down card and it flips. That’s the mission.
3. Do it before the next card is due, on a call, by text or in person.
4. Tap “We talked.” That alone counts as done and keeps the streak. Then they can add a photo, a voice clip or a few words, or skip it.
5. The find goes up in that parent’s world and joins the collection. If they skipped, a blank note with just the date goes up, and they can fill it in later.

### Pace

- The deadline, reminder and streak all follow the pace the person picked. Someone on every two weeks keeps a full streak with one card every two weeks.
- They can change the pace at any time without losing their streak.
- Someone who finishes early can flip the next card the following day.
- After two missed cards in a row, the app offers a slower pace instead of more reminders.

### Seasons

- **Season 1 is 4 cards.** That’s about 3 weeks at the weekly pace.
- **Later seasons are 8 cards**, about the same parent or someone new.
- **Card 1 is always easy:** a quick question they can text and get a funny answer to, so the first find can go up the same day.

#### Season progress

Nobody starts at zero. Season 1 has five dots: one for setup and one for each of the 4 cards. The first dot is already filled when setup ends, with the reason next to it: “Setup counts. You’re already 1 of 5 in.”

- The dots show on Home, on the screen after setup, and when a find goes up.
- Later seasons have nine dots, with the first one filled for finishing the season before.
- A dot never empties, even after a missed card. A blank note still fills one.
- Near the end, the copy points at the finish: “One more finishes Season 1.”

This comes from a [car wash study](https://msbfile03.usc.edu/digitalmeasures/jnunes/intellcont/Endowed%20Progress%20Effect-1.pdf) that gave out 300 loyalty cards. Cards with a head start were finished 34% of the time, against 19% for blank ones that needed the same number of washes. It was found through [agenticmatt’s reel](https://www.instagram.com/reel/Dfuz5dpGQxC/).

### Cards and decks

V1 ships with 30 cards in 3 decks of 10: **Before You Existed**, **Dumb Decisions** and **Love Story**.

- A deck locks after it’s used until the other decks have been played.
- Every card is secretly Light, Real or Deep, shown only when it flips.
- The first two cards are never Deep, and two Deep cards never come in a row.
- Season 1 always includes one Deep card. An 8-card season has 3 Light, 3 Real and 2 Deep.
- After the second card, people can ask for a Deep one. They can never ask for an easier one.
- Deep cards get a slower flip and leave a special find.
- One redraw a month, for cards that hit something painful.

### Reminders and streaks

- One reminder per due date, two days before, or one day before at twice a week, if no card for that date is done.
- A due date with nothing done pauses the streak. Finishing any card starts it again.
- No guilt-based notifications.

### Asking for reminders and reviews

Both asks wait until the app has given the person something good. Neither one ever shows on launch or during the setup questions.

- **Reminders:** ask right after the first find goes up. Our own screen shows what a reminder looks like, and Apple’s pop-up appears only if they tap “Set it and remind me”. Tapping “Set it, no reminders” skips the pop-up, so we can still ask later.
- **Reviews:** ask after the third find goes up, once they tap Done and land back on Home. Use Apple’s own rating pop-up, called with [requestReview](https://developer.apple.com/documentation/storekit/requesting-app-store-reviews).
- **No screen of ours before the rating pop-up.** Apple [doesn’t allow custom review prompts](https://developer.apple.com/app-store/review/guidelines/), so no “Enjoying the app?” question first.
- **Never ask for a review** after a skipped or missed card, after a Deep card, or on the same day as the reminders ask.
- **Asking again:** Apple shows the pop-up at most three times a year. After the first ask, wait for the end of a season.
- **Settings** gets a “Rate the app” link that opens the App Store page, since Apple may not show the pop-up every time we call it.

## Tabs and pages

The app has three tabs. Everything else opens from them.

| Tab | What’s there |
| --- | --- |
| Home | Current card, streak, newest finds, and the deck picker when a new card is due |
| Collection | Everything they’ve found out, by person |
| Settings | People, pace, reminders and export |

| Page | What it does |
| --- | --- |
| Setup | The quick taps at the start |
| Pick a card | Choose a deck, then flip |
| Your card | The mission, what to say, and help if it gets weird |
| Done | Tap “We talked,” then add a photo, clip or sentence, or skip |
| One find | Open something they saved |
| Switch people | Go to another parent or add someone |

## Mom and dad

Each parent has their own home page and world, because most real talks happen one on one. Both pages share one layout. Only the background, card design and finds change. Anyone can use any world for any parent.

| Who | World | Finds become |
| --- | --- | --- |
| Mom | Mom’s fridge | Notes and magnets on the door |
| Dad | Dad’s garage | Tools and things on his wall |

### Playing with one parent

Every card, label and joke is about that parent. The app never shows an empty spot for the other one.

### Playing with both

- Each person has their own card. Any number can be open at once, never two for the same person.
- People pick the parent, and the app picks the card.
- If one parent goes quiet for a while (3 weeks at the weekly pace), the app gives a small nudge, like “Dad’s garage has been quiet for 3 weeks.”
- Some cards ask each parent the same question separately, so the answers can be compared.
- Cards about them as a couple only appear if that’s turned on.

### Switching

- Swiping sideways on Home goes from one parent to the other. The other world peeks in at the edge, and tapping it works too.
- Tapping the name at the top opens the full list, which is also where people add someone.
- The app opens on whoever’s open card was flipped first, or the last person viewed.
- Finds stay in the world of the parent they came from.
- There’s one streak and one due day, no matter who they’re playing with. The first card for a due date counts; more of them fill dots but don’t add.
- An open card waits. It never blocks anyone else’s. Until the first find goes up, only the first person has a card.
- Removing a person never deletes what was saved.

## Making it less awkward

The goal is to make the first 10 seconds easy. No card should feel like an interview, so each one starts with something normal, like a photo, a song, a recipe or advice.

| Moment | What the app gives them |
| --- | --- |
| Before | A warm-up text: “Random, but I’ve got a question for you when we talk Sunday.” |
| Starting | An opener on every card, plus the backup line “This app is making me ask you this.” |
| “Why are you asking?” | “I realized I don’t really know much about you before me.” |
| One-word answer | One follow-up, like “What happened after that?” |
| It gets heavy | “You don’t have to get into it.” Stopping still counts as done. |
| After | A text to send: “I never knew that, thanks for telling me.” |

### Example card

**Deck:** Dumb Decisions · **Level:** Light

- **Mission:** Find out the dumbest thing your dad did at your age.
- **When:** On your next call, or next time you’re in the car together.
- **Say:** “This app is making me ask, what’s the worst trouble you ever got in?”
- **Follow up:** “Did your parents ever find out?”

## Weak spots and improvements

The biggest risk is people loving the idea, doing one card and never coming back.

### Fixed in V1

| Weak spot | Improvement |
| --- | --- |
| People quit after a card or two | A 4-card first season, a payoff on day 1, and cards timed to their usual call |
| One pace doesn’t fit everyone | People choose how often they get a card and can change it anytime |
| Missing a card makes people give up | The streak pauses instead of resetting |
| It feels awkward | Openers, follow-ups and a way out on every card |
| People pick the easy option | Face-down cards, hidden difficulty, deck locks and one redraw a month |
| Setup is annoying | Four taps, typing optional, no account |
| It looks like other question apps | Each parent gets their own playful world that fills up with finds |

### Saved for later

| Weak spot | Improvement |
| --- | --- |
| Hard to spread | A “Mom at 25 / Me at 25” share image, and sending a friend a face-down card |
| Accountability is only solo | A friend rescue: a friend does a card and the paused streak comes back, once a month |
| The parent is passive | A card the parent can ask their kid back, sent as a normal text |
| Losing a phone could lose memories | Voice and photo backup |

## Design

It should feel playful and chill, like a game, not a wellness app: bright flat colors, chunky shapes and jokes in the copy. Nobody is asked for a photo of their parent.

- **Home screen:** the current card, the streak, the newest finds, and the decks when it’s time to pick.
- **The flip:** a slight lift, then a 0.7-second turn with a haptic tap as it lands. This is the signature moment.
- **Collection:** finished cards stay face up with their photo, clip or sentence.
- **Words:** one mission and one opener on the front, with help lines a tap away.

### Text rules

- Sentence case everywhere, buttons included. No all caps.
- Numbers that change, like the voice clip timer, use fixed-width digits so they don’t jump around.
- A heading sits closer to the text it belongs to than to anything else.
- Text keeps the same margin from both edges of the screen on every page.
- No line ends with one leftover word. Break lines so they come out about even.

### Motion and feel

Save the big moments for the flip and the find going up. Everything else stays quick and quiet.

| Moment | What moves | Time | Haptic |
| --- | --- | --- | --- |
| Press a main button | Sinks 4 points, like a real button | 0.1 s | None |
| Flip a card | Lifts, turns over, then “I’m in” slides up | 0.7 s | Medium tap as it lands |
| Find goes up | Drops onto the fridge or wall and sticks, one burst of confetti, then the streak pops | Under 1.2 s total | Soft thud, then success |
| Season done | Finds land one after another | Under 0.7 s total | Light tap for each |
| Setup answers | Slide up in order | 0.24 s | None |
| Sheets (switch, help) | Rise from the bottom | 0.28 s | None |
| Home opens | The card blinks once | 0.2 s | None |
| Side strip | Nudges out once to hint at swiping, first 3 visits only | 0.5 s | None |

Rules:

- No animation blocks a tap. Tapping during one skips to the end.
- Nothing loops. No confetti for opening the app, saving a setting or skipping.
- Skipping still gets a quiet “It counts,” never a sad animation.
- With Reduce Motion on, the flip becomes a quick fade and everything else stays still.
- Main buttons sit at the bottom, at least 56 points tall. Smaller controls get a 44-point tap area.
- One main action per screen.
- Text grows with the phone’s text size setting, and screens scroll when it does.
- No sound in V1.

Why these choices:

- In a [1,699-person game study](https://publikationen.bibliothek.kit.edu/1000171104/152952099), extra effects on everything made players feel less capable. Effects tied to real success did the opposite, and curiosity was the best predictor of how long people kept playing.
- [Apple](https://developer.apple.com/design/human-interface-guidelines/motion) says to keep feedback brief, let people cut it short, and avoid added motion on things they do often.
- [Nielsen Norman Group](https://nngroup.com/articles/animation-duration) puts most animations between 0.1 and 0.5 seconds. The flip runs longer on purpose because it happens about once a week.
- [Duolingo](https://blog.duolingo.com/how-duolingo-streak-builds-habit) saw 1.7% more new learners still around a week later after adding streak animations. That’s a real gain but a small one, so the cards matter more than the motion.
- People remember an experience mostly by its [high point and its ending](https://www.nngroup.com/articles/peak-end-rule/). Here those are the flip and the find going up.

### App screens

All 25 screens are in the `designs` folder. The finds, dates and streaks in them are made-up examples.

## Tech stack

V1 is a native iPhone app built in Swift. If it does well, Android gets its own native app in Kotlin, so each one feels right on its own phone. There’s no backend, so there are no server costs.

| Part | Tool |
| --- | --- |
| App | Swift with [SwiftUI](https://developer.apple.com/documentation/swiftui) |
| Card flip | SwiftUI animations, with a haptic tap |
| Saved data | [SwiftData](https://developer.apple.com/documentation/swiftdata), with photos and clips stored on the phone |
| Reminders | [UserNotifications](https://developer.apple.com/documentation/usernotifications), scheduled locally |

## Privacy

- Everything stays on the phone. There’s no public feed.
- Before the first voice clip, the app tells people to ask their parent’s permission.
- Voice clips are for in-person talks, or for the user retelling the story afterward. The app doesn’t record phone calls.
- People can export everything they’ve saved at any time.

## Test before building

1. **Talk to 5–10 people aged 23–28.** Ask when they last had a real conversation with their parents and what stopped them from having more.
2. **Text one card a week to 10 people for 3 weeks.** No app needed.
3. **Build if at least 5 of the 10 finish all 3 cards.** If fewer do, fix the cards first.

## How we’ll know V1 works

These targets are starting guesses, not benchmarks.

| Measure | Target |
| --- | --- |
| Finish card 1 within a day of installing | 60% |
| Finish all 4 cards in Season 1 | 30% |
| Start Season 2 | 15% |

With no backend, these need either a small privacy-friendly analytics tool or direct check-ins with early testers.

## Competitors

The closest match is Parents Are Human, a physical deck that already suggests one card a week. Our difference has to be the app itself: the flip, the reminders, the hidden difficulty and each parent’s world.

| Product | What it is | How we’re different |
| --- | --- | --- |
| [Parents Are Human](https://parentsarehuman.com/products/parents-are-human) | A $39 deck of 50 question and 20 action cards. It claims over 200,000 sold and also has a [free digital deck](https://parentsarehuman.com/free). | Reminders, streaks, saved memories and a world that fills up with finds |
| [Storyworth](https://www.storyworth.com) and [Remento](https://www.remento.co) | Prompts the parent answers, turned into a printed book | The kid does the work and the parent needs nothing |
| [Talking Back](https://www.talkingback.app/) | A daily question for parents and teens, answered in the app | Built for adults who moved out, with real conversations instead of typed answers |
| [Elbows](https://elbowsapp.com/) | A daily question for the whole family | One parent at a time, with missions instead of questions |

No app with this same mix turned up in a short search in December 2026, but that search wasn’t exhaustive.

## After V1

### Monetization

V1 has no paywall. Once Season 1 is proven, the plan is a subscription at **$4.99 a month or $29.99 a year**, with the first 4 cards free.

- The subscription comes with a 2-week free trial.
- The paywall comes right after card 4, next to everything they’ve found out.
- Paying unlocks every season, every person and a new deck each month.
- Saved memories are never locked, even after someone cancels.
- It needs about 60 good cards first, since a weekly user goes through 52 a year.

### Paywall ideas

**Important for when the paywall gets built.** These come from [Victor Wang’s reel](https://www.instagram.com/reel/Dg8Sn72yJGo/) on his own price screen. They’re one creator’s advice, so each one needs testing here.

1. Show only the yearly plan, with a small “View all plans” link for monthly. He says to start with this one.
2. Run sales only a few days a year.
3. Keep testing the screen, one change at a time.
4. Put “No commitment, cancel anytime” under the button.
5. Show the yearly price per week too. $29.99 a year is about $0.58 a week.
6. Offer a lower price to people who skip the free trial.

The paywall should never show up during setup or before the first find is up. People should get a real answer from their parent before they see a price.

### Sibling plan

One person pays and their siblings get in too. Siblings share the same parents, so one sale can bring in two or three people who all have a reason to use the app.

- **How it works:** Apple’s [Group Purchases](https://developer.apple.com/news/scale-subscriptions-with-group-purchases) launched on December 14, 2026. One person buys several seats of a subscription and invites the others, who join with their own Apple Accounts.
- **Price:** one set price per seat, or cheaper seats as the group grows. The sibling discount still needs to be picked.
- **When to offer it:** after a find goes up, never during setup. For example: “Does your brother know this about Mom?”
- **Marketing angle:** “You and your sister have the same mom. Ask her the same question and see who gets the better story.”
- **Free version first:** let people text a find to a sibling with an invite to the app. This tests whether siblings care before any plan gets built.
- **Each sibling keeps their own fridge.** Everything still stays on their own phone. A shared fridge is a separate later idea because it needs a server.
- **Leave Apple’s [Family Sharing](https://developer.apple.com/news/?id=ksfkdwpr) off.** It would give up to five family members the subscription for free, and it can’t be turned off once it’s on.
- **To build it:** StoreKit 2 and Xcode 27.3 or later.

Found through [hudsonfstudio’s reel](https://www.instagram.com/reel/DhGS9pFxkKF/).

### Launch

1. Put up a waitlist page now.
2. Post “Mom at 25 / Me at 25” videos on TikTok.
3. When the subscription starts, run a real limited offer: one year free for the first 1,000 people, 48 hours only. Post it in [r/AppGiveaway](https://www.reddit.com/r/AppGiveaway/).

### Later ideas

- Physical card deck
- Voice clips that come back on birthdays
- Year recap video
- Shared worlds for siblings
- Possibly dropping the honor system: if a lot of people tap “We talked” without talking, a card could need something small saved before it counts

## Open questions

- [ ] Is the name final? Before I Knew You is a working title, and trademarks and App Store names haven’t been checked.
- [ ] Claude Code writes the first 30 cards. Who reads through them and cuts the bad ones?
