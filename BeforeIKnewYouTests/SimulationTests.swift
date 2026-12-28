import Foundation
import Testing
@testable import BeforeIKnewYou

/// 60 random households of 1, 2 and 4 people play until they run out, changing their minds along the way.
struct SimulationTests {
    @Test(arguments: [1, 2, 4])
    func manyPlayers(people: Int) {
        var totalCards = 0
        var severalOpen = 0
        var removedWithCardOpen = 0
        for seed in UInt64(0)..<60 {
            var rng = SeededGenerator(seed: seed &* 7919 &+ UInt64(people))
            func pick<T>(_ items: [T]) -> T { items.randomElement(using: &rng)! }
            func chance(_ n: Int) -> Bool { Int.random(in: 0..<n, using: &rng) == 0 }

            let time = TestClock(2026, 12, 7)
            var game = makeGame(
                who: people == 1 ? pick([.mom, .dad, .other]) : .both,
                age: pick(AgeGroup.allCases.map(Optional.some) + [nil]),
                living: pick(Living.allCases.map(Optional.some) + [nil]), couple: chance(2),
                obstacle: pick(Obstacle.allCases.map(Optional.some) + [nil]), pace: pick(Pace.allCases),
                seed: seed, clock: time)
            for i in 0..<max(0, people - 2) where people == 4 {
                game.addPerson(kind: .other, name: "Extra \(i)", world: .fridge, pronoun: .they)
            }
            var steps = 0

            while steps < 2000 {
                steps += 1
                time.advance(days: pick([1, 1, 2, 5, 8, 17, 40]))
                game.refresh()
                if game.state.paceOfferShowing { game.answerPaceOffer(slowDown: chance(2)) }

                if chance(12) {
                    game.setAnswers(age: pick(AgeGroup.allCases), living: pick(Living.allCases),
                                    obstacle: game.state.obstacle, couple: chance(2))
                }
                if chance(20) {
                    let count = game.state.streak.count
                    game.setSchedule(pace: pick(Pace.allCases), talkDay: chance(5) ? nil : Int.random(in: 1...7, using: &rng))
                    #expect(game.state.streak.count == count, "pace change moved the streak, seed \(seed)")
                }
                if chance(40), game.state.activePeople.count > 1 {
                    let gone = pick(game.state.activePeople).id
                    let others = game.state.openCards.filter { $0.personID != gone }
                    if game.state.openCard(for: gone) != nil { removedWithCardOpen += 1 }
                    game.removePerson(gone)
                    #expect(game.state.openCards == others, "removal touched another card, seed \(seed)")
                }
                // New faces stop joining halfway, so every household can reach the end.
                if people > 1, steps < 1000, chance(60) { game.addPerson(kind: pick([.mom, .dad]), name: "Pat", world: .garage, pronoun: .they) }
                checkSeasons(&game)

                // Flip any number of the cards on offer.
                for person in game.state.activePeople where game.canFlip(person) && !chance(3) {
                    guard let now = game.state.person(person.id), game.canFlip(now) else { continue }
                    let before = game.dealer.rolledOver(now, game.state)
                    let onlyDeep = !game.dealer.remaining(before, game.state).contains { $0.level != .deep }
                    let redraw = game.state.pendingRedraw?.personID == now.id
                    let wantDeep = chance(4) && game.dealer.deepAllowed(now, game.state)
                    guard let deck = game.randomOpenDeck(now),
                          let card = game.flip(person: now.id, deck: deck, wantDeep: wantDeep) else {
                        Issue.record("could not flip, seed \(seed)"); break
                    }
                    totalCards += 1
                    #expect(before.kept.contains { $0.cardID == card.id } == false, "repeat, seed \(seed)")
                    #expect(game.dealer.fits(card, now, game.state), "filter, seed \(seed)")
                    if before.kept.count < 2 { #expect(card.level != .deep, "early Deep, seed \(seed)") }
                    if card.level == .deep, before.kept.last?.level == .deep { #expect(onlyDeep, "double Deep, seed \(seed)") }
                    if redraw { #expect(card.level != .deep, "Deep redraw, seed \(seed)") }
                }
                let owners = game.state.openCards.map(\.personID)
                #expect(Set(owners).count == owners.count, "two cards for one person, seed \(seed)")
                if owners.count > 1 { severalOpen += 1 }
                if game.state.finds.isEmpty { #expect(owners.count <= 1, "unlocked early, seed \(seed)") }

                let entitled = chance(2)
                if let id = owners.first, chance(8), game.canRedraw(id, entitled: entitled) { game.redraw(id, entitled: entitled); continue }
                // Finish none, one or several of them.
                for id in owners where chance(2) {
                    guard let target = game.state.schedule.nextDue else { continue }
                    let alreadyDone = game.state.schedule.done?.contains { $0.due == target } ?? false
                    let count = game.state.streak.count
                    // Finishing clears everyone's "late" mark, so compare whose card is which.
                    let others = game.state.openCards.filter { $0.personID != id }.map { "\($0.personID) \($0.cardID)" }
                    #expect(game.finishCard(for: id) != nil)
                    #expect(game.state.streak.count == count + (alreadyDone ? 0 : 1), "streak, seed \(seed)")
                    #expect(game.state.streak.paused == false)
                    #expect(game.state.openCards.map { "\($0.personID) \($0.cardID)" } == others, "another card changed, seed \(seed)")
                    checkSeasons(&game)
                }

                if game.state.openCards.isEmpty, game.state.activePeople.allSatisfy({ game.isOut($0) }) {
                    #expect(game.state.schedule.nextDue == nil, "due date with nothing left, seed \(seed)")
                    break
                }
            }
            #expect(steps < 2000, "never ran out or got stuck, seed \(seed)")
            #expect(!game.state.activePeople.isEmpty)
            for person in game.state.people {
                #expect(Set(person.kept.map(\.cardID)).count == person.kept.count)
            }
        }
        #expect(totalCards > 5000)
        if people > 1 {
            #expect(severalOpen > 0)
            #expect(removedWithCardOpen > 0)
        }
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
