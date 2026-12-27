import Foundation
import Testing
@testable import BeforeIKnewYou

let cards = CardLibrary.load()

let chicago = TimeZone(identifier: "America/Chicago")!

/// A clock the test can move.
final class TestClock {
    var date: Date
    var zone: TimeZone
    init(_ year: Int, _ month: Int, _ day: Int, hour: Int = 10, zone: TimeZone = chicago) {
        self.zone = zone
        date = LocalDay(year: year, month: month, day: day).date(hour: hour, in: zone)
    }
    var clock: AppClock { AppClock(now: { self.date }, zone: { self.zone }) }
    var today: LocalDay { LocalDay(date, in: zone) }
    func advance(days: Int) { date = today.adding(days).date(hour: 10, in: zone) }
    func set(_ day: LocalDay, hour: Int = 10) { date = day.date(hour: hour, in: zone) }
}

/// A game just past setup. 7 December 2026 is a Monday.
func makeGame(who: Who = .mom, age: AgeGroup? = .twenties, living: Living? = .no, couple: Bool = false,
              obstacle: Obstacle? = .awkward, pace: Pace = .weekly, seed: UInt64 = 1,
              clock: TestClock = TestClock(2026, 12, 7), library: [Card] = cards) -> Game {
    var game = Game(cards: library, clock: clock.clock, random: RandomSource(SeededGenerator(seed: seed)))
    game.state.setup.who = who
    game.state.setup.age = age
    game.state.setup.living = living
    game.state.setup.couple = couple
    game.state.setup.obstacle = obstacle
    game.state.setup.otherName = "Linda"
    game.state.schedule.pace = pace
    game.finishSetup()
    return game
}

extension Game {
    var first: Person { state.activePeople[0] }

    /// Flips from a random open deck and finishes the card.
    @discardableResult
    mutating func play(_ id: UUID? = nil, wantDeep: Bool = false) -> Card? {
        let person = state.person(id) ?? first
        guard let deck = randomOpenDeck(person),
              let card = flip(person: person.id, deck: deck, wantDeep: wantDeep) else { return nil }
        finishCard(for: person.id)
        return card
    }
}
