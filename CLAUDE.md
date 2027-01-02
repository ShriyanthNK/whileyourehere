# Rules for this project

Read `BUILD_PROMPT.md` for the full job. These are the rules that must hold in every session.

- Native iPhone app: Swift and SwiftUI. No third-party packages, no backend, no accounts, no analytics, no network calls.
- If files disagree: `BUILD_PROMPT.md` wins, then `designs/`, then `PRD.md`.
- Build V1 only. V1 launches completely free (`AppInfo.freeForEveryone`). Keep the subscription code (Apple StoreKit 2: first card free, $39.99 a year with a 2-week trial or $7.99 a month, saved things never locked, Family Sharing off) for later. No sibling plan, sharing features or Android.
- There is never a combined "Both" home. Mom and Dad are separate pages.
- Copy comes word for word from the designs. Sentence case, no all caps, no guilt, no exclamation marks beyond the ones in the designs.
- Never ask for a photo of a parent. Never record phone calls.
- The person picks the parent and the deck. The app picks the card.
- "We talked" counts right away, on the honor system.
- All dates go through the injected clock, never `Date()` directly.
- Commit and push every change to GitHub.
- After every change: build, run the tests, and look at a simulator screenshot of any screen you touched.
- Write any choice the files don't cover in `DECISIONS.md`, one line each.
