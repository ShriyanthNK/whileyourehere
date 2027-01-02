# Answers for App Store Connect

## App Privacy
"Do you or your third-party partners collect data from this app?" **No.**
Nothing is sent off the device and there are no third-party packages. Result: "Data Not Collected".
If you later add analytics, a backend or crash reporting, this answer must change.

## Age rating ([new questions](https://developer.apple.com/news/upcoming-requirements/?id=07242025a))
No violence, sexual content, profanity, drugs, gambling, contests, web browsing, user-to-user chat, ads or public user content. Answer "None" or "No" throughout; expect **4+**. The cards are about family history; if the form asks about mature themes, reread the Deep cards first.

## Export compliance
Already answered in the app (`ITSAppUsesNonExemptEncryption` = false).

## Notes for App Review (paste in)
No account or sign-in is needed. The app is completely free: no purchases and no subscription. Open the app, answer the short setup (or tap Skip), tap "Flip my first card", pick a card, tap "We talked", type a few words and put it up. Everything is stored on the device and the app makes no network calls. Camera and microphone are asked only when adding a photo or voice clip. Notifications are optional.

## EU trader status
You must declare this even if you skip the EU ([Apple's help page](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)). If you declare as a trader, your address and phone are shown publicly. Read it before choosing.

## Screenshots
Upload one 6.9-inch iPhone set ([sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)); iPad isn't needed, the app is iPhone only.

## Your checklist
- [ ] Choose the name and search the store for it
- [ ] Feedback email: put it in `AppInfo.feedbackEmail` and the privacy policy
- [ ] Put privacy-policy.html and a support page online ([GitHub Pages](https://pages.github.com) is free; its repository has to be public, so use one with only those pages)
- [ ] Create the app record, then put its ID in `AppInfo.appStoreID`
- [ ] Age rating, App Privacy, EU trader status
- [ ] Upload build from Xcode, try it in TestFlight on your phone
- [ ] Ask a parent or friend to try it with no help from you

## Review notes saved for when it is paid again

No account or sign-in is needed. The first card is free. New cards and adding people need the auto-renewing subscription (yearly with a 2-week trial, or monthly), bought with Apple's in-app purchase. The paywall appears after the first card is texted (or "I'll ask in person or later"), after the first answer is saved, and on locked items; Restore, Terms and Privacy are on it, and Manage/Restore/Redeem are in Settings. Open the app, answer the short setup (or tap Skip), tap "Flip my first card", pick a card, tap "We talked", type a few words and put it up. Everything is stored on the device; the only network use is Apple's StoreKit. Camera and microphone are asked only when adding a photo or voice clip. Notifications are optional.
