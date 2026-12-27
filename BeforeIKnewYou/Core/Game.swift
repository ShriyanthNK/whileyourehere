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
            addPerson(kind: .other, name: draft.otherName.trimmed, world: draft.otherWorld, pronoun: draft.otherPronoun)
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

    mutating func removePerson(_ id: UUID) {
        guard let i = index(id) else { return }
        state.people[i].removed = true
        // Their open card closes without touching the streak. It stays used.
        if state.open?.personID == id { state.open = nil }
        if state.pendingRedraw?.personID == id { state.pendingRedraw = nil }
        if state.lastViewed == id { state.lastViewed = state.activePeople.first?.id }
        if state.activePeople.isEmpty {
            state.schedule.nextDue = nil
        }
        ensureDueDate()
    }

    /// Who Home should show when the app opens.
    var openingPerson: Person? {
        let active = state.activePeople
        let owed = state.open?.personID ?? state.pendingRedraw?.personID
        return active.first { $0.id == owed } ?? active.first { $0.id == state.lastViewed } ?? active.first
    }

    // MARK: Availability

    func isOut(_ person: Person) -> Bool {
        state.open?.personID != person.id && dealer.remaining(person, state).isEmpty
    }

    private var anyoneHasCards: Bool { state.open != nil || state.activePeople.contains { !isOut($0) } }

    var finishedToday: Bool { state.lastFinished.map { $0 >= today } ?? false }

    func canFlip(_ person: Person) -> Bool {
        if state.open != nil || finishedToday || person.removed { return false }
        if let redraw = state.pendingRedraw, redraw.personID != person.id { return false }
        return !dealer.openDecks(person, state).isEmpty
    }

    func randomOpenDeck(_ person: Person) -> Deck? {
        if let redraw = state.pendingRedraw, redraw.personID == person.id,
           dealer.openDecks(person, state).contains(redraw.deck) { return redraw.deck }
        return random.pick(dealer.openDecks(person, state))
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
        state.people[i].lockedDecks = dealer.locks(after: card.deck, state.people[i], state)
        state.people[i].deals.append(Deal(cardID: card.id, deck: card.deck, level: card.level, season: state.people[i].season))
        state.open = OpenCard(personID: id, cardID: card.id, isFirst: isFirst)
        state.pendingRedraw = nil
        state.lastViewed = id
        ensureDueDate()
        return card
    }

    /// Marks the open card done. The streak moves now, with a blank find saved.
    @discardableResult
    mutating func finishOpenCard() -> Find? {
        refresh()
        guard let open = state.open, let i = index(open.personID),
              let d = state.people[i].deals.lastIndex(where: { $0.cardID == open.cardID }) else { return nil }
        let deal = state.people[i].deals[d]
        let day = today
        let late = state.schedule.nextDue.map { isPast($0) } ?? false

        state.people[i].deals[d].finished = true
        state.people[i].lastFinished = day
        state.open = nil
        state.lastFinished = day
        state.streak.count += 1
        state.streak.paused = false
        if !late { state.streak.missedInRow = 0 }

        // On time counts even if travel has already moved the local day past the due day.
        let due = state.schedule.nextDue ?? day
        state.schedule.nextDue = DueDates.afterFinishing(
            due: due, today: late ? day : min(day, due), pace: state.schedule.pace, talkDay: state.schedule.talkDay)
        state.schedule.dueZone = clock.zone().identifier
        state.schedule.countedThrough = nil

        let find = Find(personID: open.personID, cardID: open.cardID, deck: deal.deck, level: deal.level,
                        day: day, season: deal.season, late: late)
        state.finds.append(find)
        if !anyoneHasCards { state.schedule.nextDue = nil }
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
        ensureDueDate()
        guard let due = state.schedule.nextDue else { return }
        var missed = 0
        if state.open != nil {
            // The open card keeps its date. Count each schedule date that has gone by.
            var date = state.schedule.countedThrough ?? due
            while isPast(date) {
                missed += 1
                date = DueDates.following(date, pace: state.schedule.pace, talkDay: state.schedule.talkDay)
            }
            if missed > 0 { state.schedule.countedThrough = date }
        } else {
            var date = due
            while isPast(date) {
                missed += 1
                date = DueDates.following(date, pace: state.schedule.pace, talkDay: state.schedule.talkDay)
            }
            if missed > 0 {
                state.schedule.nextDue = date
                state.schedule.dueZone = clock.zone().identifier
            }
        }
        guard missed > 0 else { return }
        state.streak.paused = true
        state.streak.missedInRow += missed
        if state.streak.missedInRow >= 2, !state.paceOfferMade, state.schedule.pace.slower != nil {
            state.paceOfferMade = true
            state.paceOfferShowing = true
        }
    }

    /// Is the open card past its due day?
    var openCardIsMissed: Bool {
        guard state.open != nil, let due = state.schedule.nextDue else { return false }
        return isPast(due)
    }

    private mutating func ensureDueDate() {
        guard state.setup.step == .done else { return }
        if !anyoneHasCards {
            state.schedule.nextDue = nil
            state.schedule.countedThrough = nil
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
        guard changed, state.schedule.nextDue != nil else { return }
        state.schedule.nextDue = DueDates.first(pace: pace, talkDay: talkDay, from: today)
        state.schedule.dueZone = clock.zone().identifier
        state.schedule.countedThrough = nil
    }

    mutating func answerPaceOffer(slowDown: Bool) {
        state.paceOfferShowing = false
        if slowDown, let slower = state.schedule.pace.slower {
            setSchedule(pace: slower, talkDay: state.schedule.talkDay)
            state.streak.missedInRow = 0
        }
    }

    // MARK: Redraw

    var redrawsLeft: Int { state.redrawMonth == today.monthKey ? 0 : 1 }

    /// A redraw needs one left this month and a non-Deep card to replace it with.
    var canRedraw: Bool {
        guard redrawsLeft > 0, let open = state.open, let person = state.person(open.personID) else { return false }
        return dealer.unused(person, state).contains { $0.level != .deep }
    }

    @discardableResult
    mutating func redraw() -> PendingRedraw? {
        guard canRedraw, let open = state.open, let i = index(open.personID),
              let d = state.people[i].deals.lastIndex(where: { $0.cardID == open.cardID }) else { return nil }
        state.people[i].deals[d].redrawn = true
        let deck = state.people[i].deals[d].deck
        state.open = nil
        state.redrawMonth = today.monthKey
        state.pendingRedraw = PendingRedraw(personID: open.personID, deck: deck)
        let decks = dealer.openDecks(state.people[i], state)
        if !decks.contains(deck), let other = random.pick(decks) { state.pendingRedraw?.deck = other }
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
        ensureDueDate()
    }

    // MARK: Quiet

    /// Whole weeks without a finished card, once it has been three card periods.
    func quietWeeks(_ person: Person) -> Int? {
        if isOut(person) || state.open?.personID == person.id { return nil }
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
        let person = state.person(find.personID)
        let ended = person.map { $0.celebratedSeason >= find.season } ?? false
        return ReviewPolicy.shouldAsk(.init(
            finds: state.finds.count, cardWasSkipped: find.isBlank, cardWasLate: find.late,
            cardWasDeep: find.level == .deep, endedSeason: ended, today: today,
            reminderScreenDay: state.reminderScreenDay, secondReminderAskDay: state.secondReminderAskDay,
            lastAsk: state.lastReviewAsk))
    }

    /// Only once Apple has actually been asked, so an interrupted wait doesn't count.
    mutating func recordReviewAsk() { state.lastReviewAsk = today }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
