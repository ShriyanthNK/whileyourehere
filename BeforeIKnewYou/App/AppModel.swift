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

    var state: GameState { game.state }

    init(store: Store, clock: AppClock = .system, random: RandomSource = RandomSource()) {
        self.store = store
        game = Game(state: store.load(), cards: CardLibrary.load(), clock: clock, random: random)
        wake()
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
        if state.route == .tabs, state.setup.step == .done { celebrateIfNeeded() }
        homeBlinks += 1
    }

    /// Every change goes through here so it is saved at once.
    @discardableResult
    func change<T>(_ work: (inout Game) -> T) -> T {
        let before = PageID.of(state, overlay: overlay)
        let result = work(&game)
        turnPage(from: before, to: PageID.of(state, overlay: overlay))
        store.save(game.state)
        Reminders.sync(ReminderBuilder.plan(game), zone: game.clock.zone())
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
            if let pending = game.redraw(id) {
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
        if state.finds.count == 1, state.reminderScreenDay == nil {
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
        if change({ $0.takeReviewChance() }) {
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
            guard state.route == .tabs, tab == .home, overlay == nil, sheet == nil else { return }
            change { $0.recordReviewAsk() }
            shouldAskReview = true
        }
    }

    func cancelReviewWait() {
        reviewWait?.cancel()
        reviewWait = nil
        TouchWatcher.stop()
    }

    /// Shows our own small screen once more, a beat after the find has landed.
    private func offerRemindersAgain() {
        guard game.secondReminderAskIsDue else { return }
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
        if addSomeone { overlay = .person(nil) }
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

extension AppModel {
    /// The weekday when they have a talk day, otherwise how long is left.
    func dueDay(_ due: LocalDay) -> String {
        let away = due - game.today
        return state.schedule.talkDay == nil && away >= 0 ? DueDates.countdown(away) : due.weekdayName
    }
}

extension AppModel {
    /// Back to where this card was left: waiting for an answer, or the card itself.
    func showCard() {
        go(openCard?.texted == true ? .sent : .mission)
    }

    /// A tapped reminder goes to the card it was about, or Home when there are none or several.
    func openFromReminder() {
        guard state.setup.step == .done else { return }
        sheet = nil
        overlay = nil
        tab = .home
        if state.openCards.count == 1, let open = state.openCards.first {
            show(open.personID)
            showCard()
        } else {
            if let person = game.openingPerson { show(person.id) }
            go(.tabs)
        }
    }
}
