import Foundation

/// Which cards a person can get. No state of its own.
struct Dealer {
    static let firstSeasonCards = 4
    static let laterSeasonCards = 8

    let cards: [Card]
    private let byID: [String: Card]

    init(cards: [Card]) {
        self.cards = cards
        byID = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
    }

    func card(_ id: String) -> Card? { byID[id] }

    // MARK: Filters

    func fits(_ card: Card, _ person: Person, _ state: GameState) -> Bool {
        // A skipped question takes the safest answer.
        if card.deck == .loveStory, person.skipLove == true { return false }
        // "parent" cards are for parents. "elder" ones also suit grandparents, aunts and uncles.
        if let from = card.from {
            let relation = World.relation(of: person)
            if relation != .parent && !(from == "elder" && relation == .elder) { return false }
        }
        if card.notFor?.contains(World.relation(of: person).rawValue) == true { return false }
        if !card.ages.contains(state.age ?? .teen) { return false }
        if card.needsInPerson, (state.living ?? .no) == .no { return false }
        if card.aboutCouple, !(state.couple && person.kind != .other) { return false }
        return true
    }

    /// Cards that fit them and that they haven't kept. Redrawn ones count: they come round again.
    func unused(_ person: Person, _ state: GameState) -> [Card] {
        let kept = Set(person.kept.map(\.cardID))
        return cards.filter { !kept.contains($0.id) && fits($0, person, state) }
    }

    /// Unused cards that can come up right now, so not the ones sitting out after a redraw.
    func drawable(_ person: Person, _ state: GameState) -> [Card] {
        let aside = Set(person.deals.filter { $0.redrawn && $0.back != true }.map(\.cardID))
        return unused(person, state).filter { !aside.contains($0.id) }
    }

    /// Unused cards that could still be dealt at some point.
    func remaining(_ person: Person, _ state: GameState) -> [Card] {
        let left = unused(person, state)
        // The first two cards are never Deep, so Deep cards alone can't carry a newcomer.
        let nonDeep = left.filter { $0.level != .deep }
        let stillNeeded = max(0, 2 - person.kept.count)
        return nonDeep.count >= stillNeeded ? left : nonDeep
    }

    // MARK: Seasons

    static func standardLength(season: Int) -> Int { season == 1 ? firstSeasonCards : laterSeasonCards }

    /// Cards in the current season, shortened when the person is running out.
    func seasonLength(_ person: Person, _ state: GameState) -> Int {
        let standard = Dealer.standardLength(season: person.season)
        if person.celebratedSeason >= person.season { return person.finishedThisSeason }
        let openNow = state.openCard(for: person.id) == nil ? 0 : 1
        return min(standard, person.finishedThisSeason + openNow + remaining(person, state).count)
    }

    func isSeasonComplete(_ person: Person, _ state: GameState) -> Bool {
        person.finishedThisSeason > 0 && person.finishedThisSeason >= seasonLength(person, state)
    }

    /// The person with the season number their next card belongs to.
    func rolledOver(_ person: Person, _ state: GameState) -> Person {
        guard isSeasonComplete(person, state), !remaining(person, state).isEmpty else { return person }
        var next = person
        next.celebratedSeason = person.season
        next.season += 1
        return next
    }

    // MARK: Levels

    private func deepQuota(length: Int, season: Int) -> Int {
        if season == 1 { return 1 }
        return length >= 6 ? 2 : length >= 3 ? 1 : 0
    }

    /// Whether a Deep card may be the next one.
    func deepAllowed(_ person: Person, _ state: GameState) -> Bool {
        let person = rolledOver(person, state)
        let left = remaining(person, state)
        guard left.contains(where: { $0.level == .deep }), person.kept.count >= 2 else { return false }
        if !left.contains(where: { $0.level != .deep }) { return true }
        if person.kept.last?.level == .deep { return false }
        let inSeason = person.deals.filter { $0.season == person.season }
        // Redrawn Deep cards still count, so a redraw never brings a second one.
        let dealtDeep = inSeason.filter { $0.level == .deep }.count
        let position = inSeason.filter { !$0.redrawn }.count + 1
        if person.season == 1, position < 3 { return false }
        return dealtDeep < deepQuota(length: seasonLength(person, state), season: person.season)
    }

    /// The level the season's mix asks for next.
    func targetLevel(_ person: Person, _ state: GameState, random: RandomSource) -> Level {
        let person = rolledOver(person, state)
        if person.kept.isEmpty { return .light }
        let inSeason = person.deals.filter { $0.season == person.season }
        let kept = inSeason.filter { !$0.redrawn }
        let length = seasonLength(person, state)
        let slotsLeft = max(1, length - kept.count)
        let dealtDeep = inSeason.filter { $0.level == .deep }.count
        let deepLeft = max(0, deepQuota(length: length, season: person.season) - dealtDeep)

        if deepAllowed(person, state), deepLeft > 0 {
            // Forced when the later slots can't hold the Deep cards still owed without touching.
            if slotsLeft / 2 < deepLeft { return .deep }
            if random.chance(deepLeft, of: slotsLeft) { return .deep }
        }

        let nonDeep = length - deepQuota(length: length, season: person.season)
        let lightQuota = (nonDeep + 1) / 2
        let realQuota = nonDeep - lightQuota
        let lightLeft = max(0, lightQuota - kept.filter { $0.level == .light }.count)
        let realLeft = max(0, realQuota - kept.filter { $0.level == .real }.count)
        if lightLeft + realLeft == 0 { return random.chance(1, of: 2) ? .light : .real }
        return random.chance(lightLeft, of: lightLeft + realLeft) ? .light : .real
    }

    private static func closest(to level: Level) -> [Level] {
        switch level {
        case .light: [.light, .real, .deep]
        case .real: [.real, .light, .deep]
        case .deep: [.deep, .real, .light]
        }
    }

    /// Cards of this deck that may be dealt right now.
    private func dealable(_ person: Person, _ state: GameState, deck: Deck, neverDeep: Bool) -> [Card] {
        let person = rolledOver(person, state)
        let deep = (!neverDeep || onlyDeepLeft(person, state)) && deepAllowed(person, state)
        return drawable(person, state).filter { $0.deck == deck && ($0.level != .deep || deep) }
    }

    /// A redraw is never Deep, unless Deep cards are all there is.
    private func onlyDeepLeft(_ person: Person, _ state: GameState) -> Bool {
        !drawable(person, state).contains { $0.level != .deep }
    }

    // MARK: Decks

    func openDecks(_ person: Person, _ state: GameState) -> [Deck] {
        let redraw = state.pendingRedraw?.personID == person.id
        // Counted once for all the decks, not once per deck.
        let next = rolledOver(person, state)
        let deep = (!redraw || onlyDeepLeft(next, state)) && deepAllowed(next, state)
        let ready = Set(drawable(next, state).filter { $0.level != .deep || deep }.map(\.deck))
        let withCards = Deck.allCases.filter { ready.contains($0) }
        let unlocked = withCards.filter { !person.lockedDecks.contains($0) }
        return unlocked.isEmpty ? withCards : unlocked
    }

    /// The lock list after a deck is used.
    func locks(after deck: Deck, _ person: Person, _ state: GameState) -> [Deck] {
        var locked = person.lockedDecks
        if !locked.contains(deck) { locked.append(deck) }
        let left = Set(remaining(person, state).map(\.deck))
        let withCards = Deck.allCases.filter { left.contains($0) }
        // Once every deck has had a turn, only the one just used stays locked.
        // Never more than two locked, however many decks there are.
        return withCards.allSatisfy(locked.contains) || locked.count >= 3 ? [deck] : locked
    }

    // MARK: The deal

    /// Chooses a card at random from the ones allowed in this deck.
    func deal(_ person: Person, _ state: GameState, deck: Deck, wantDeep: Bool, random: RandomSource) -> Card? {
        let redraw = state.pendingRedraw?.personID == person.id
        let pool = dealable(person, state, deck: deck, neverDeep: redraw)
        if pool.isEmpty { return nil }

        if person.kept.isEmpty {
            let light = pool.filter { $0.level == .light && $0.worksByText }
            if let obstacle = state.obstacle, obstacle != .curious {
                let matched = light.filter { $0.firstCardFor.contains(obstacle) }
                if !matched.isEmpty { return random.pick(matched) }
            }
            if !light.isEmpty { return random.pick(light) }
        }

        var target = targetLevel(person, state, random: random)
        if wantDeep, !redraw, deepAllowed(person, state) { target = .deep }
        for level in Dealer.closest(to: target) {
            let matching = pool.filter { $0.level == level }
            if !matching.isEmpty { return random.pick(matching) }
        }
        return nil
    }
}
