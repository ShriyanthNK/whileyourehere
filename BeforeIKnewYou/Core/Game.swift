import Foundation

/// Every rule that changes the saved state. Plain Swift with an injected clock and random source.
struct Game {
    var state: GameState
    let dealer: Dealer
    var clock: AppClock
    let random: RandomSource

    init(state: GameState = GameState(), cards: [Card], clock: AppClock, random: RandomSource = RandomSource()) {
        self.state = state
        self.dealer = Dealer(cards: cards)
        self.clock = clock
        self.random = random
        adoptOldSave()
    }

    /// Older saves held one open card for everyone. It becomes that person's card.
    mutating func adoptOldSave() {
        guard let old = state.open else { return }
        var card = old
        // Its date had already been counted as missed, so the schedule moves on from there.
        if let counted = state.schedule.countedThrough {
            card.missed = true
            state.schedule.nextDue = counted
        }
        state.openCards = [card]
        if state.route == .mission || state.route == .sent { state.lastViewed = card.personID }
        state.open = nil
        state.schedule.countedThrough = nil
    }

    var today: LocalDay { clock.today }

    private func index(_ id: UUID) -> Int? { state.people.firstIndex { $0.id == id } }

    // MARK: Setup

    mutating func finishSetup() {
        let draft = state.setup
        state.age = draft.age
        state.living = draft.living
        state.obstacle = draft.obstacle
        state.couple = draft.who == .both && draft.couple
        state.people = []
        let mom = draft.momName.trimmed.isEmpty ? "Mom" : draft.momName.trimmed
        let dad = draft.dadName.trimmed.isEmpty ? "Dad" : draft.dadName.trimmed
        switch draft.who ?? .mom {
        case .mom: addPerson(kind: .mom, name: mom, world: .fridge, pronoun: .she)
        case .dad: addPerson(kind: .dad, name: dad, world: .garage, pronoun: .he)
        case .both:
            addPerson(kind: .mom, name: mom, world: .fridge, pronoun: .she)
            addPerson(kind: .dad, name: dad, world: .garage, pronoun: .he)
        case .other:
            let name = draft.otherName.trimmed
            addPerson(kind: .other, name: name, world: World.starting(kind: .other, name: name, used: []),
                      pronoun: draft.otherPronoun)
            if let i = state.people.indices.last { state.people[i].relation = draft.otherRelation }
        }
        state.lastViewed = state.people.first?.id
        state.setup.step = .done
        ensureDueDate()
    }

    // MARK: People

    @discardableResult
    mutating func addPerson(kind: PersonKind, name: String, world: World, pronoun: Pronoun) -> UUID {
        // Adding Mom or Dad back brings their finds and used cards with them.
        if kind != .other, let i = state.people.firstIndex(where: { $0.kind == kind && $0.removed }) {
            state.people[i].removed = false
            state.people[i].name = name
            state.people[i].world = world
            state.people[i].addedDay = today
            ensureDueDate()
            return state.people[i].id
        }
        let person = Person(kind: kind, name: name.isEmpty ? "Them" : name, world: world, pronoun: pronoun, addedDay: today)
        state.people.append(person)
        ensureDueDate()
        return person.id
    }

    mutating func updatePerson(_ id: UUID, name: String, world: World, pronoun: Pronoun) {
        guard let i = index(id) else { return }
        if !name.trimmed.isEmpty { state.people[i].name = name.trimmed }
        state.people[i].world = world
        if state.people[i].kind == .other { state.people[i].pronoun = pronoun }
    }

    /// Everything they have moves with them, because finds belong to the person.
    mutating func setPlace(_ id: UUID, _ world: World) {
        guard let i = index(id) else { return }
        state.people[i].world = world
    }

    mutating func setSkipLove(_ id: UUID, _ on: Bool) {
        guard let i = index(id) else { return }
        state.people[i].skipLove = on
        takeBackUnfitCard(i)
        returnRedrawnCards()
    }

    mutating func setRelation(_ id: UUID, _ relation: Relation) {
        guard let i = index(id) else { return }
        state.people[i].relation = relation
        takeBackUnfitCard(i)
        returnRedrawnCards()
    }

    /// A waiting card that no longer suits them goes back, without using a redraw.
    private mutating func takeBackUnfitCard(_ i: Int) {
        let person = state.people[i]
        guard let open = state.openCard(for: person.id), let card = dealer.card(open.cardID),
              !dealer.fits(card, person, state) else { return }
        state.openCards.removeAll { $0.personID == person.id }
        if let d = state.people[i].deals.lastIndex(where: { $0.cardID == open.cardID }) {
            state.people[i].deals.remove(at: d)
        }
    }

    /// A redrawn card sits out until the rest of its deck has come up. Then it goes back in.
    /// The card just redrawn stays out, so it can't come straight back.
    mutating func returnRedrawnCards() {
        for i in state.people.indices {
            let person = state.people[i]
            guard person.deals.contains(where: { $0.redrawn && $0.back != true }) else { continue }
            // Deep cards are never a redraw's replacement, so they don't keep a deck going.
            let fresh = Set(dealer.drawable(person, state).filter { $0.level != .deep }.map(\.deck))
            for d in person.deals.indices.dropLast() {
                let deal = person.deals[d]
                if deal.redrawn, !fresh.contains(deal.deck) { state.people[i].deals[d].back = true }
            }
            // Nothing at all left to flip, say after a setting changed: even the last one comes back.
            let now = state.people[i]
            if state.openCard(for: now.id) == nil, dealer.drawable(now, state).isEmpty {
                for d in now.deals.indices where now.deals[d].redrawn { state.people[i].deals[d].back = true }
            }
        }
    }

    /// The place to have selected when adding someone. Someone coming back gets the one they had.
    func startingPlace(kind: PersonKind, name: String) -> World {
        if kind != .other, let before = state.people.first(where: { $0.kind == kind && $0.removed }) { return before.world }
        return World.starting(kind: kind, name: name, used: state.activePeople.map(\.world))
    }

    mutating func removePerson(_ id: UUID) {
        guard let i = index(id) else { return }
        state.people[i].removed = true
        // Only their card closes, without touching the streak. It stays used.
        state.openCards.removeAll { $0.personID == id }
        if state.pendingRedraw?.personID == id { state.pendingRedraw = nil }
        if state.lastViewed == id { state.lastViewed = state.activePeople.first?.id }
        if state.activePeople.isEmpty {
            state.schedule.nextDue = nil
        }
        ensureDueDate()
    }

    /// Who Home should show when the app opens: whoever's open card was flipped first.
    var openingPerson: Person? {
        let active = state.activePeople
        let first = state.openCards.lazy.compactMap { card in active.first { $0.id == card.personID } }.first
        return first ?? active.first { $0.id == state.lastViewed } ?? active.first
    }

    // MARK: Availability

    func isOut(_ person: Person) -> Bool {
        state.openCard(for: person.id) == nil && dealer.remaining(person, state).isEmpty
    }

    private var anyoneHasCards: Bool { !state.openCards.isEmpty || state.activePeople.contains { !isOut($0) } }

    /// Until the very first find goes up, only the first person has a card.
    func isUnlocked(_ person: Person) -> Bool {
        !state.finds.isEmpty || state.activePeople.first { !isOut($0) }?.id == person.id
    }

    func canFlip(_ person: Person) -> Bool {
        if person.removed || state.openCard(for: person.id) != nil || !isUnlocked(person) {
            return false
        }
        return !dealer.openDecks(person, state).isEmpty
    }

    func randomOpenDeck(_ person: Person) -> Deck? {
        if let redraw = state.pendingRedraw, redraw.personID == person.id,
           dealer.openDecks(person, state).contains(redraw.deck) { return redraw.deck }
        return random.pick(dealer.openDecks(person, state))
    }

    // MARK: Due dates

    private func isDone(_ date: LocalDay) -> Bool { state.schedule.done?.contains { $0.due == date } ?? false }

    private func date(after due: LocalDay) -> LocalDay {
        let pace = state.schedule.pace
        if let later = state.schedule.done?.map(\.due).filter({ $0 > due }).min() { return later }
        if state.schedule.talkDay != nil {
            return DueDates.following(due, pace: pace, talkDay: state.schedule.talkDay)
        }
        // With no talk day, the next one counts from when this one's first card was finished.
        let days = pace == .twiceWeekly ? 3 : Int(pace.periodDays)
        guard let done = state.schedule.done?.first(where: { $0.due == due }) else { return due.adding(days) }
        return max(done.on.adding(days), due.adding(1))
    }

    /// The next due date with nothing done, which is the one worth a reminder.
    var reminderDue: LocalDay? {
        guard var date = state.schedule.nextDue else { return nil }
        while isDone(date) { date = self.date(after: date) }
        return date
    }

    /// The next `count` due dates from the first one with nothing done.
    func reminderDates(_ count: Int) -> [LocalDay] {
        guard var next = reminderDue else { return [] }
        var dates = [next]
        while dates.count < count {
            next = date(after: next)
            if !isDone(next) { dates.append(next) }
        }
        return dates
    }

    // MARK: The card loop

    /// Picks a card and records it as open. Save the state before animating anything.
    @discardableResult
    mutating func flip(person id: UUID, deck: Deck, wantDeep: Bool = false) -> Card? {
        refresh()
        guard let i = index(id), canFlip(state.people[i]) else { return nil }
        guard let card = dealer.deal(state.people[i], state, deck: deck, wantDeep: wantDeep, random: random) else { return nil }
        state.people[i] = dealer.rolledOver(state.people[i], state)
        let isFirst = state.people[i].kept.isEmpty
        let lockedBefore = state.people[i].lockedDecks
        state.people[i].lockedDecks = dealer.locks(after: card.deck, state.people[i], state)
        state.people[i].deals.append(Deal(cardID: card.id, deck: card.deck, level: card.level, season: state.people[i].season))
        state.openCards.append(OpenCard(personID: id, cardID: card.id, isFirst: isFirst, day: today,
                                        lockedBefore: lockedBefore))
        if state.pendingRedraw?.personID == id { state.pendingRedraw = nil }
        state.lastViewed = id
        ensureDueDate()
        return card
    }

    /// Marks one person's open card done. The streak moves now, with a blank find saved.
    @discardableResult
    mutating func finishCard(for id: UUID) -> Find? {
        refresh()
        guard let open = state.openCard(for: id), let i = index(id),
              let d = state.people[i].deals.lastIndex(where: { $0.cardID == open.cardID }) else { return nil }
        let deal = state.people[i].deals[d]
        let day = today
        let late = state.streak.paused
        // Extra cards count toward the same date, so they never bank weeks ahead.
        let target = state.schedule.nextDue ?? day

        state.people[i].deals[d].finished = true
        state.people[i].lastFinished = day
        state.openCards.removeAll { $0.personID == id }
        state.lastFinished = day
        // Only the first card for a due date adds to the streak, whoever it's about.
        if !isDone(target) {
            state.streak.count += 1
            state.schedule.done = (state.schedule.done ?? []) + [DoneDate(due: target, on: day)]
        }
        state.streak.paused = false
        state.streak.missedInRow = 0
        for n in state.openCards.indices { state.openCards[n].missed = nil }

        let find = Find(personID: id, cardID: open.cardID, deck: deal.deck, level: deal.level,
                        day: day, season: deal.season, late: late)
        state.finds.append(find)
        returnRedrawnCards()
        ensureDueDate()
        return find
    }

    /// Whether a due day has passed, both here and where it was set.
    func isPast(_ due: LocalDay) -> Bool {
        let home = TimeZone(identifier: state.schedule.dueZone) ?? clock.zone()
        return today > due && LocalDay(clock.now(), in: home) > due
    }

    /// Catches up on due dates that went by. Safe to call any time.
    mutating func refresh() {
        guard state.setup.step == .done else { return }
        returnRedrawnCards()
        ensureDueDate()
        for n in state.openCards.indices where state.openCards[n].day == nil { state.openCards[n].day = today }
        guard var date = state.schedule.nextDue, isPast(date) else { return }
        var missed = 0
        while isPast(date) {
            // A date with any card done is never late, and the others just wait.
            if !isDone(date) { missed += 1 }
            date = self.date(after: date)
        }
        state.schedule.nextDue = date
        state.schedule.dueZone = clock.zone().identifier
        state.schedule.done?.removeAll { $0.due < date }
        guard missed > 0 else { return }
        for n in state.openCards.indices { state.openCards[n].missed = true }
        state.streak.paused = true
        state.streak.missedInRow += missed
        if state.streak.missedInRow >= 2, !state.paceOfferMade, state.schedule.pace.slower != nil {
            state.paceOfferMade = true
            state.paceOfferShowing = true
        }
    }

    /// Did a date go by with nothing done while this person's card was open?
    func cardIsMissed(_ id: UUID) -> Bool { state.openCard(for: id)?.missed == true }

    private mutating func ensureDueDate() {
        guard state.setup.step == .done else { return }
        if !anyoneHasCards {
            state.schedule.nextDue = nil
            state.schedule.done = nil
        } else if state.schedule.nextDue == nil {
            state.schedule.nextDue = DueDates.first(pace: state.schedule.pace, talkDay: state.schedule.talkDay, from: today)
            state.schedule.dueZone = clock.zone().identifier
        }
    }

    // MARK: Pace

    mutating func setSchedule(pace: Pace, talkDay: Int?) {
        let changed = pace != state.schedule.pace || talkDay != state.schedule.talkDay
        state.schedule.pace = pace
        state.schedule.talkDay = talkDay
        guard changed, let old = state.schedule.nextDue else { return }
        let new = DueDates.first(pace: pace, talkDay: talkDay, from: today)
        // A date that already had its card stays done when it moves.
        let done = state.schedule.done?.first { $0.due == old }
        state.schedule.done = done.map { [DoneDate(due: new, on: $0.on)] }
        state.schedule.nextDue = new
        state.schedule.dueZone = clock.zone().identifier
    }

    mutating func answerPaceOffer(slowDown: Bool) {
        state.paceOfferShowing = false
        if slowDown, let slower = state.schedule.pace.slower {
            setSchedule(pace: slower, talkDay: state.schedule.talkDay)
            state.streak.missedInRow = 0
        }
    }

    mutating func markTexted(_ id: UUID) {
        guard let i = state.openCards.firstIndex(where: { $0.personID == id }) else { return }
        state.openCards[i].texted = true
    }

    // MARK: Redraw

    /// Only counts without a plan. With one, redraws never run out.
    var redrawsLeft: Int { state.redrawMonth == today.monthKey ? 0 : 1 }

    /// A redraw needs a non-Deep card to replace this one with, and without a plan, this month's redraw.
    func canRedraw(_ id: UUID, entitled: Bool = false) -> Bool {
        guard entitled || redrawsLeft > 0, state.openCard(for: id) != nil,
              let person = state.person(id) else { return false }
        return dealer.unused(person, state).contains { $0.level != .deep }
    }

    @discardableResult
    mutating func redraw(_ id: UUID, entitled: Bool = false) -> PendingRedraw? {
        guard canRedraw(id, entitled: entitled), let open = state.openCard(for: id), let i = index(id),
              let d = state.people[i].deals.lastIndex(where: { $0.cardID == open.cardID }) else { return nil }
        state.people[i].deals[d].redrawn = true
        let deck = state.people[i].deals[d].deck
        state.openCards.removeAll { $0.personID == id }
        // A card sent back doesn't use up its deck.
        state.people[i].lockedDecks = open.lockedBefore ?? state.people[i].lockedDecks.filter { $0 != deck }
        if !entitled { state.redrawMonth = today.monthKey }
        returnRedrawnCards()
        state.pendingRedraw = PendingRedraw(personID: id, deck: deck)
        let decks = dealer.openDecks(state.people[i], state)
        // Once every card in their deck has been shown, move to a deck that still has a new one.
        let shown = Set(state.people[i].deals.map(\.cardID))
        let fresh = Set(dealer.unused(state.people[i], state)
            .filter { $0.level != .deep && !shown.contains($0.id) }.map(\.deck))
        if !decks.contains(deck) || !fresh.contains(deck) {
            let new = decks.filter { fresh.contains($0) }
            // Nothing new anywhere: stay put if the deck is open, and let cards come round again.
            if let other = random.pick(new.isEmpty && !decks.contains(deck) ? decks : new) { state.pendingRedraw?.deck = other }
        }
        return state.pendingRedraw
    }

    // MARK: Seasons

    /// The person whose finished season hasn't been celebrated yet.
    var seasonToCelebrate: Person? {
        state.activePeople.first { $0.celebratedSeason < $0.season && dealer.isSeasonComplete($0, state) }
    }

    mutating func markCelebrated(_ id: UUID) {
        guard let i = index(id) else { return }
        state.people[i].celebratedSeason = state.people[i].season
    }

    mutating func startNextSeason(_ id: UUID) {
        guard let i = index(id), !dealer.remaining(state.people[i], state).isEmpty else { return }
        state.people[i].celebratedSeason = state.people[i].season
        state.people[i].season += 1
        state.lastViewed = id
    }

    // MARK: Settings

    mutating func setAnswers(age: AgeGroup?, living: Living?, obstacle: Obstacle?, couple: Bool) {
        state.age = age
        state.living = living
        state.obstacle = obstacle
        state.couple = couple
        returnRedrawnCards()
        ensureDueDate()
    }

    // MARK: Quiet

    /// Whole weeks without a finished card, once it has been three card periods.
    func quietWeeks(_ person: Person) -> Int? {
        if isOut(person) || state.openCard(for: person.id) != nil { return nil }
        let days = today - (person.lastFinished ?? person.addedDay)
        guard Double(days) >= state.schedule.pace.periodDays * 3 else { return nil }
        return max(1, days / 7)
    }

    // MARK: Asking again about reminders

    var secondReminderAskIsDue: Bool {
        ReminderPlan.asksAgain(
            finds: state.finds.count, declined: state.remindersDeclined == true,
            askedBefore: state.secondReminderAskDay != nil, remindersOn: state.reminders,
            findToday: state.finds.last?.day == today, reviewToday: state.lastReviewAsk == today)
    }

    // MARK: Reviews

    /// Call when the person lands back on Home after a find. Each find gets one chance.
    mutating func takeReviewChance() -> Bool {
        guard let id = state.reviewCandidate, let find = state.find(id) else { return false }
        state.reviewCandidate = nil
        return ReviewPolicy.shouldAsk(.init(
            saved: state.finds.filter { !$0.isBlank }.count, cardWasSkipped: find.isBlank, cardWasLate: find.late,
            cardWasDeep: find.level == .deep, today: today,
            reminderScreenDay: state.reminderScreenDay, secondReminderAskDay: state.secondReminderAskDay,
            version: AppInfo.version, lastAskedVersion: state.reviewedVersion))
    }

    /// Only once Apple has actually been asked, so an interrupted wait doesn't count.
    mutating func recordReviewAsk() {
        state.lastReviewAsk = today
        state.reviewedVersion = AppInfo.version
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
