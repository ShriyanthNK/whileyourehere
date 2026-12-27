import Foundation
import Testing
@testable import BeforeIKnewYou

/// 500 random people play until they run out, changing their minds along the way.
struct SimulationTests {
    @Test func fiveHundredPeople() {
        var totalCards = 0
        var removedEveryone = 0
        for seed in UInt64(0)..<500 {
            var rng = SeededGenerator(seed: seed &* 7919 &+ 3)
            func pick<T>(_ items: [T]) -> T { items.randomElement(using: &rng)! }
            func chance(_ n: Int) -> Bool { Int.random(in: 0..<n, using: &rng) == 0 }

            let time = TestClock(2026, 12, 7)
            var game = makeGame(
                who: pick(Who.allCases), age: pick(AgeGroup.allCases.map(Optional.some) + [nil]),
                living: pick(Living.allCases.map(Optional.some) + [nil]), couple: chance(2),
                obstacle: pick(Obstacle.allCases.map(Optional.some) + [nil]), pace: pick(Pace.allCases),
                seed: seed, clock: time)
            var streak = 0
            var steps = 0

            while steps < 600 {
                steps += 1
                time.advance(days: pick([1, 1, 2, 5, 8, 17, 40]))
                game.refresh()
                if game.state.paceOfferShowing { game.answerPaceOffer(slowDown: chance(2)) }

                if chance(12) {
                    game.setAnswers(age: pick(AgeGroup.allCases), living: pick(Living.allCases),
                                    obstacle: game.state.obstacle, couple: chance(2))
                }
                if chance(20) { game.setSchedule(pace: pick(Pace.allCases), talkDay: chance(5) ? nil : Int.random(in: 1...7, using: &rng)) }
                if chance(40), game.state.activePeople.count > 1 { game.removePerson(pick(game.state.activePeople).id) }
                if chance(60) { game.addPerson(kind: pick([.mom, .dad]), name: "Pat", world: .garage, pronoun: .they) }
                checkSeasons(&game)

                if game.state.open == nil {
                    let ready = game.state.activePeople.filter { game.canFlip($0) }
                    if ready.isEmpty {
                        // Nothing to flip must mean everyone is out, never that the app is stuck.
                        if !game.finishedToday, game.state.pendingRedraw == nil {
                            #expect(game.state.activePeople.allSatisfy { game.isOut($0) }, "stuck, seed \(seed)")
                            #expect(game.state.schedule.nextDue == nil)
                            break
                        }
                        if let pending = game.state.pendingRedraw,
                           let person = game.state.person(pending.personID), game.dealer.openDecks(person, game.state).isEmpty {
                            game.state.pendingRedraw = nil
                            Issue.record("redraw with no replacement, seed \(seed)")
                        }
                        continue
                    }
                    let person = pick(ready)
                    let before = game.dealer.rolledOver(person, game.state)
                    let onlyDeep = !game.dealer.remaining(before, game.state).contains { $0.level != .deep }
                    let redraw = game.state.pendingRedraw != nil
                    let wantDeep = chance(4) && game.dealer.deepAllowed(person, game.state)
                    guard let deck = game.randomOpenDeck(person),
                          let card = game.flip(person: person.id, deck: deck, wantDeep: wantDeep) else {
                        Issue.record("could not flip, seed \(seed)"); break
                    }
                    totalCards += 1
                    #expect(before.deals.contains { $0.cardID == card.id } == false, "repeat, seed \(seed)")
                    #expect(game.dealer.fits(card, person, game.state), "filter, seed \(seed)")
                    if before.kept.count < 2 { #expect(card.level != .deep, "early Deep, seed \(seed)") }
                    if card.level == .deep, before.kept.last?.level == .deep { #expect(onlyDeep, "double Deep, seed \(seed)") }
                    if redraw { #expect(card.level != .deep, "Deep redraw, seed \(seed)") }
                }
                if chance(8), game.canRedraw { game.redraw(); continue }
                if chance(5) { continue }
                if game.state.open != nil {
                    #expect(game.finishOpenCard() != nil)
                    streak += 1
                    #expect(game.state.streak.count == streak, "streak, seed \(seed)")
                    checkSeasons(&game)
                }
            }
            #expect(steps < 600, "never ran out, seed \(seed)")
            if game.state.activePeople.isEmpty { removedEveryone += 1 }
            for person in game.state.people {
                #expect(Set(person.deals.map(\.cardID)).count == person.deals.count)
            }
        }
        #expect(totalCards > 5000)
        #expect(removedEveryone == 0)
    }

    private func checkSeasons(_ game: inout Game) {
        for person in game.state.activePeople {
            let length = game.dealer.seasonLength(person, game.state)
            if person.celebratedSeason < person.season {
                #expect(length >= person.finishedThisSeason)
                #expect(length <= Dealer.standardLength(season: person.season))
            }
        }
        while let person = game.seasonToCelebrate {
            game.markCelebrated(person.id)
            game.startNextSeason(person.id)
        }
    }
}
