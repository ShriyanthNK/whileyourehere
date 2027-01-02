import UIKit
import Observation
import SwiftUI

enum AppTab: Hashable { case home, collection, settings }

/// Pages that open over the tabs.
enum Overlay: Hashable {
    case find(UUID)
    case editFind(UUID)
    case person(UUID?)
    case answers
    case place(UUID)
}

enum BottomSheetKind: Hashable, Identifiable {
    case switcher, help, privacy, talkDay, reminders, secondAsk
    var id: Self { self }
}

/// Why the paywall is up, which decides the picture on it.
struct PaywallVisit: Equatable {
    enum Reason { case firstCard, firstAnswer, locked }
    var reason: Reason
    var personID: UUID
}

@MainActor @Observable
final class AppModel {
    private(set) var game: Game
    @ObservationIgnored let store: Store
    @ObservationIgnored let media = MediaStore()

    var tab: AppTab = .home
    var overlay: Overlay? {
        willSet { turnPage(from: PageID.of(state, overlay: overlay), to: PageID.of(state, overlay: newValue)) }
    }
    var sheet: BottomSheetKind?
    var collectionPerson: UUID?
    var shouldAskReview = false
    /// The page on its way out.
    var leaving: Leaving?
    /// Which way the last sideways swipe went, so the page can slide to match.
    @ObservationIgnored var swipeStep = 0
    /// Set only while the "Reminder drop" has a page to play over.
    var dropFrom: UIImage?
    @ObservationIgnored private var reviewWait: Task<Void, Never>?
    var homeBlinks = 0
    let plan: Subscriptions
    var paywall: PaywallVisit?
    /// Set once the paywall has shown, so nothing else asks for anything until the app is left.
    @ObservationIgnored var paywallThisVisit = false
    /// Set when something went wrong, so no review is asked for until the app is left.
    @ObservationIgnored var failedThisVisit = false
    var notificationsOff = false

    var state: GameState { game.state }

    init(store: Store, clock: AppClock = .system, random: RandomSource = RandomSource(), plan: Subscriptions? = nil) {
        self.store = store
        self.plan = plan ?? Subscriptions(everyoneFree: AppInfo.freeForEveryone, now: clock.now)
        game = Game(state: store.load(), cards: CardLibrary.load(), clock: clock, random: random)
        self.plan.changed = { [weak self] in self?.planChanged() }
        wake()
        self.plan.start()
    }

    /// Run on launch and whenever the app comes back.
    func wake() {
        change { game in
            game.refresh()
            // Closing the app mid-flip lands on the card that was already saved.
            if case .pick(let person, _) = game.state.route, game.state.openCard(for: person) != nil {
                game.state.lastViewed = person
                game.state.route = .mission
            }
            if game.state.route == .mission || game.state.route == .sent,
               game.state.openCard(for: game.state.lastViewed) == nil {
                game.state.route = .tabs
            }
            if game.state.route == .tabs, let person = game.openingPerson { game.state.lastViewed = person.id }
        }
        // A flip left waiting when the plan ran out goes no further.
        if case .pick(let person, _) = state.route, game.needsPlan(forCardFor: person, entitled: plan.entitled) {
            change { $0.state.route = .tabs }
        }
        if state.route == .tabs, state.setup.step == .done {
            // The pace screen held back after the paywall shows now.
            if state.remindWaits == true, !paywallThisVisit, paywall == nil {
                change {
                    $0.state.remindWaits = false
                    $0.state.reminderScreenDay = $0.today
                    $0.state.route = .remind
                }
            } else {
                celebrateIfNeeded()
            }
        }
        homeBlinks += 1
        Task { notificationsOff = await Reminders.isBlocked() }
    }

    /// Every change goes through here so it is saved at once.
    @discardableResult
    func change<T>(_ work: (inout Game) -> T) -> T {
        let before = PageID.of(state, overlay: overlay)
        let result = work(&game)
        turnPage(from: before, to: PageID.of(state, overlay: overlay))
        store.save(game.state)
        Reminders.sync(ReminderBuilder.plan(game, locked: !plan.entitled && game.state.usedFreeCard), zone: game.clock.zone())
        return result
    }

    /// The screen hasn't redrawn yet, so a picture taken now is still the page being left.
    private func turnPage(from: PageID, to: PageID) {
        // The first reminder screen has its own way in.
        guard from.name != to.name, dropFrom == nil, !UIAccessibility.isVoiceOverRunning,
              let image = Screenshot.ofWindow() else { return }
        leaving = Leaving(image: image, forward: to.depth >= from.depth)
    }

    /// For a page that swaps within one screen. Call it just before the swap.
    func turnWithin(forward: Bool) {
        turnPage(from: PageID(name: "a", depth: forward ? 0 : 1), to: PageID(name: "b", depth: forward ? 1 : 0))
    }

    func go(_ route: Route) { change { $0.state.route = route } }

    var currentPerson: Person? {
        state.activePeople.first { $0.id == state.lastViewed } ?? game.openingPerson
    }

    func show(_ id: UUID) {
        change {
            if $0.state.activePeople.count > 1, $0.state.lastViewed != id { $0.state.seenSwipeTip = true }
            $0.state.lastViewed = id
        }
    }

    /// Moves to the neighbouring person. There's nobody past either end, so it stops there.
    func swipe(_ step: Int) {
        let people = state.activePeople
        guard people.count > 1, let current = currentPerson,
              let i = people.firstIndex(where: { $0.id == current.id }) else { return }
        guard people.indices.contains(i + step) else { return }
        swipeStep = step
        show(people[i + step].id)
    }

    // MARK: The card loop

    func startPick(_ person: Person, deck: Deck? = nil) {
        // One open card each, so asking for another goes back to it.
        if state.openCard(for: person.id) != nil {
            show(person.id)
            showCard()
            return
        }
        if game.needsPlan(forCardFor: person.id, entitled: plan.entitled) {
            showPaywall(.locked, for: person.id)
            return
        }
        guard let deck = deck ?? game.randomOpenDeck(person) else { return }
        change { game in
            game.state.lastViewed = person.id
            game.state.route = .pick(person: person.id, deck: deck)
        }
    }

    /// The card of the person on screen.
    var openCard: OpenCard? { state.openCard(for: currentPerson?.id) }

    func weTalked() {
        guard let id = currentPerson?.id else { return }
        change { game in
            if let find = game.finishCard(for: id) { game.state.route = .save(find: find.id) }
        }
    }

    func redraw() {
        sheet = nil
        guard let id = currentPerson?.id else { return }
        change { game in
            if let pending = game.redraw(id, entitled: plan.entitled) {
                game.state.route = .pick(person: pending.personID, deck: pending.deck)
            }
        }
    }

    func updateFind(_ id: UUID, _ work: (inout Find) -> Void) {
        change { game in
            guard let i = game.state.finds.firstIndex(where: { $0.id == id }) else { return }
            work(&game.state.finds[i])
        }
    }

    /// "Done" on the screen where the find goes up.
    func doneWithFind(_ id: UUID) {
        change { $0.state.reviewCandidate = id }
        leaveFind()
    }

    /// Leaving a find that was just made. The very first one asks about pace on the way out.
    func leaveFind() {
        if state.finds.count == 1, !plan.entitled, state.paywallAnswerShown != true,
           let person = state.finds.first?.personID {
            // The paywall takes this spot, so the pace screen waits for the next visit.
            change {
                $0.state.paywallAnswerShown = true
                $0.state.remindWaits = $0.state.reminderScreenDay == nil
            }
            paywallThisVisit = true
            finishFlow()
            showPaywall(.firstAnswer, for: person)
        } else if state.finds.count == 1, state.reminderScreenDay == nil, state.remindWaits != true {
            // A picture of the page being left, for the reminder to drop over. VoiceOver skips the show.
            if !UIAccessibility.isVoiceOverRunning { dropFrom = Screenshot.ofWindow() }
            change { game in
                game.state.reminderScreenDay = game.today
                game.state.route = .remind
            }
        } else {
            finishFlow()
        }
    }

    /// Editing lands on the find it changed; a note that's still blank has nothing to show.
    func finishEditing(_ id: UUID) {
        if let find = state.find(id), !find.isBlank {
            overlay = .find(id)
        } else {
            closeOverlay()
        }
    }

    func finishFlow() {
        tab = .home
        overlay = nil
        change { $0.state.route = .tabs }
        if !celebrateIfNeeded() { landedOnHome() }
    }

    @discardableResult
    func celebrateIfNeeded() -> Bool {
        guard let person = game.seasonToCelebrate else { return false }
        go(.seasonDone(person: person.id))
        return true
    }

    func landedOnHome() {
        // Never right after the paywall.
        guard !paywallThisVisit else { return }
        if !failedThisVisit, change({ $0.takeReviewChance() }) {
            askForReviewSoon()
        } else {
            offerRemindersAgain()
        }
    }

    /// Two quiet seconds on Home, then Apple's own pop-up. Any tap, or leaving, calls it off.
    private func askForReviewSoon() {
        TouchWatcher.watch { [weak self] in self?.cancelReviewWait() }
        reviewWait = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            TouchWatcher.stop()
            guard state.route == .tabs, tab == .home, overlay == nil, sheet == nil, paywall == nil,
                  !failedThisVisit else { return }
            change { $0.recordReviewAsk() }
            shouldAskReview = true
        }
    }

    func somethingFailed() {
        failedThisVisit = true
        cancelReviewWait()
    }

    func cancelReviewWait() {
        reviewWait?.cancel()
        reviewWait = nil
        TouchWatcher.stop()
    }

    /// Shows our own small screen once more, a beat after the find has landed.
    private func offerRemindersAgain() {
        guard game.secondReminderAskIsDue, state.trialAsked != true else { return }
        Task {
            // Nothing to offer if Apple's pop-up has already been answered.
            guard await Reminders.isUndecided() else { return }
            try? await Task.sleep(for: .milliseconds(700))
            guard state.route == .tabs, overlay == nil, sheet == nil, game.secondReminderAskIsDue else { return }
            change { $0.state.secondReminderAskDay = $0.today }
            sheet = .secondAsk
        }
    }

    func leaveSeasonDone(_ person: UUID, keepGoing: Bool, switchTo: UUID? = nil, addSomeone: Bool = false) {
        change { game in
            game.markCelebrated(person)
            if keepGoing { game.startNextSeason(person) }
            if let switchTo { game.state.lastViewed = switchTo }
        }
        finishFlow()
        if addSomeone { self.addSomeone() }
    }

    func closeOverlay() {
        overlay = nil
        celebrateIfNeeded()
    }

    #if DEBUG
    func replace(_ state: GameState) {
        change { $0.state = state }
    }
    #endif
}

// MARK: The plan

extension AppModel {
    func showPaywall(_ reason: PaywallVisit.Reason, for person: UUID? = nil) {
        // Never before they've flipped a real card.
        guard state.usedFreeCard, !plan.entitled, let person = person ?? currentPerson?.id else { return }
        cancelReviewWait()
        sheet = nil
        paywallThisVisit = true
        paywall = PaywallVisit(reason: reason, personID: person)
    }

    /// The reminders they'd get, soonest first.
    var nudgePreview: [PlannedReminder] {
        ReminderBuilder.preview(game, locked: !plan.entitled && state.usedFreeCard)
    }

    /// "Tomorrow", "Sunday", "In 2 weeks".
    func when(_ reminder: PlannedReminder) -> String {
        let day = LocalDay(reminder.fireDate, in: game.clock.zone())
        let days = day - game.today
        return switch days {
        case ...0: "Today"
        case 1: "Tomorrow"
        case 2...6: LocalDay.weekdayNames[day.weekday - 1]
        case 7...10: "In a week"
        case 11...17: "In 2 weeks"
        default: day.short
        }
    }

    /// "Not now" on the paywall. Without a plan, this is where we ask about nudges, while there's
    /// still something to nudge them about.
    func closePaywall() {
        let reason = paywall?.reason
        paywall = nil
        if reason == .locked { askFreeUserAgain() }
        guard reason == .firstCard || reason == .firstAnswer, !plan.entitled, !notificationsOff,
              !state.reminders, state.reminderScreenDay == nil else { return }
        Task {
            // Long enough for the paywall to be gone from the picture the drop plays over.
            try? await Task.sleep(for: .milliseconds(450))
            guard paywall == nil, state.reminderScreenDay == nil else { return }
            if !UIAccessibility.isVoiceOverRunning { dropFrom = Screenshot.ofWindow() }
            change {
                $0.state.remindWaits = false
                $0.state.reminderScreenDay = $0.today
                $0.state.route = .remind
            }
        }
    }

    /// Someone without a plan never reaches a third find, so their one second ask comes when they
    /// reach for another card and pass on the plans.
    private func askFreeUserAgain() {
        let due = { [self] in
            !plan.entitled && state.remindersDeclined == true && state.secondReminderAskDay == nil
                && !state.reminders && !nudgePreview.isEmpty
        }
        guard due() else { return }
        Task {
            // Nothing to offer if Apple's pop-up has already been answered.
            guard await Reminders.isUndecided() else { return }
            try? await Task.sleep(for: .milliseconds(600))
            guard paywall == nil, state.route == .tabs, overlay == nil, sheet == nil, due() else { return }
            change { $0.state.secondReminderAskDay = $0.today }
            sheet = .secondAsk
        }
    }

    /// Leaving the nudge screen: back to a card that's still waiting, or Home.
    func finishRemind() {
        if !plan.entitled, openCard != nil {
            tab = .home
            showCard()
        } else {
            finishFlow()
        }
    }

    /// Whether the first card can still lead to the paywall.
    var firstPaywallWaiting: Bool {
        !plan.entitled && state.finds.isEmpty && state.paywallCardShown != true
    }

    /// Right after the first card is texted, or they say they'll ask another way. Once.
    func offerFirstPaywall(for person: UUID) {
        guard firstPaywallWaiting else { return }
        change { $0.state.paywallCardShown = true }
        showPaywall(.firstCard, for: person)
    }

    func addSomeone() {
        if game.needsPlanToAddSomeone(entitled: plan.entitled) {
            showPaywall(.locked)
        } else {
            overlay = .person(nil)
        }
    }

    /// Closes the paywall after a purchase. A new trial asks for notifications, once.
    func planStarted(trial: Bool) {
        paywall = nil
        planChanged()
        guard trial, state.trialAsked != true else { return }
        change { $0.state.trialAsked = true }
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            let granted = await Reminders.requestPermission()
            notificationsOff = !granted
            change {
                $0.state.reminders = granted
                if !granted { $0.state.remindersDeclined = true }
            }
            planChanged()
        }
    }

    /// Keeps the trial warning in step with the plan: set while it will charge, gone once cancelled.
    func planChanged() {
        let zone = game.clock.zone()
        let notice: (body: String, fireDate: Date)? = plan.status.flatMap { status in
            guard status.trial, status.willRenew, let expires = status.expires else { return nil }
            return (TrialNotice.line(status, zone: zone), TrialNotice.date(expires: expires, zone: zone))
        }
        Reminders.syncTrial(notice, zone: zone, now: game.clock.now())
        // Card reminders depend on whether new cards are open to them.
        change { _ in }
    }

    /// The warning shown inside the app when notifications are off.
    var trialNotice: String? {
        guard notificationsOff, let status = plan.status, status.trial, status.willRenew,
              let expires = status.expires, state.trialNoticeClosed != expires,
              game.clock.now() >= TrialNotice.date(expires: expires, zone: game.clock.zone()) else { return nil }
        return TrialNotice.line(status, zone: game.clock.zone())
    }

    func closeTrialNotice() {
        let expires = plan.status?.expires
        change { $0.state.trialNoticeClosed = expires }
    }
}

extension AppModel {
    /// Once they've saved something, Home says so when nothing can bring them back.
    var showsNudgeLine: Bool {
        !state.finds.isEmpty && state.nudgeLineClosed != true && trialNotice == nil
            && (!state.reminders || notificationsOff)
    }

    /// Asks Apple if it still can, and otherwise opens the app's page in iPhone Settings.
    func turnOnNudges() {
        Task {
            if await Reminders.isBlocked() {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    await UIApplication.shared.open(url)
                }
                // Already wanted, so they start the moment iPhone allows them.
                change { $0.state.reminders = true }
                return
            }
            let granted = await Reminders.requestPermission()
            notificationsOff = !granted
            change { $0.state.reminders = granted }
        }
    }

    /// Back to where this card was left: waiting for an answer, or the card itself.
    func showCard() {
        go(openCard?.texted == true ? .sent : .mission)
    }

    /// A tapped reminder goes to the card it was about, or Home when there are none or several.
    func openFromReminder() {
        guard state.setup.step == .done else { return }
        paywall = nil
        sheet = nil
        overlay = nil
        tab = .home
        if state.openCards.count == 1, let open = state.openCards.first {
            show(open.personID)
            showCard()
        } else {
            if let person = game.openingPerson { show(person.id) }
            go(.tabs)
            // Nothing open and the free card used: the nudge was about hearing another story.
            if state.openCards.isEmpty { showPaywall(.locked) }
        }
    }
}
