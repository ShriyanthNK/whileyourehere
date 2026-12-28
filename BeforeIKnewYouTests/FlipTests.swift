import Foundation
import Testing
@testable import BeforeIKnewYou

/// Flip whenever, redraw without limit, and nothing banked or lost along the way.
struct FlipWheneverTests {
    @Test func threeInARowForTwoPeopleKeepsOneStreakStep() {
        var game = makeGame(who: .both)
        let dad = game.state.activePeople[1].id
        for _ in 0..<3 {
            #expect(game.play() != nil)
            #expect(game.play(dad) != nil)
        }
        #expect(game.state.finds.count == 6)
        #expect(game.state.streak.count == 1)
    }

    @Test func extraCardsDoNotBankWeeks() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        for _ in 0..<5 { game.play() }
        let next = game.reminderDue!
        // Nothing done for the following week, so it pauses however many were flipped before.
        time.set(next.adding(1))
        game.refresh()
        #expect(game.state.streak.paused)
        #expect(game.state.streak.count == 1)
    }

    @Test func anOpenCardBlocksOnlyThatPerson() {
        var game = makeGame(who: .both)
        game.play()
        let mom = game.first.id, dad = game.state.activePeople[1].id
        let open = game.flip(person: mom, deck: game.randomOpenDeck(game.first)!)!
        #expect(game.flip(person: mom, deck: .foodStories) == nil)
        #expect(game.state.openCard(for: mom)?.cardID == open.id)
        #expect(game.canFlip(game.state.activePeople[1]))
        #expect(game.flip(person: dad, deck: game.randomOpenDeck(game.state.activePeople[1])!) != nil)
    }
}

struct UnlimitedRedrawTests {
    /// Redraws until `times` new cards have come up, checking each against what's already gone by.
    private func redraw(_ game: inout Game, times: Int) -> [Card] {
        let id = game.first.id
        var seen = [game.dealer.card(game.state.openCard(for: id)!.cardID)!]
        for _ in 0..<times {
            let pending = game.redraw(id, entitled: true)!
            let card = game.flip(person: id, deck: pending.deck)!
            #expect(card.level != .deep)
            #expect(card.id != seen.last!.id)
            // Back only once nothing else non-Deep in its deck was still waiting.
            if seen.contains(where: { $0.id == card.id }) {
                let shown = Set(seen.map(\.id))
                let waiting = game.dealer.unused(game.first, game.state)
                    .filter { $0.deck == card.deck && $0.level != .deep && !shown.contains($0.id) }
                #expect(waiting.isEmpty)
            }
            seen.append(card)
        }
        return seen
    }

    @Test func tenInARowNeverRepeats() {
        for seed in UInt64(0)..<40 {
            var game = makeGame(seed: seed)
            game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
            let seen = redraw(&game, times: 10)
            #expect(Set(seen.map(\.id)).count == 11)
            #expect(game.state.finds.isEmpty)
            #expect(game.state.streak.count == 0)
            #expect(game.first.finishedThisSeason == 0)
            #expect(game.redrawsLeft == 1, "a paid redraw doesn't use up the free one")
        }
    }

    @Test func hundredsInARowComeRoundAgainWithoutBreaking() {
        var game = makeGame()
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        let seen = redraw(&game, times: 500)
        let pool = game.dealer.unused(game.first, game.state).count + 1
        #expect(seen.count == 501)
        #expect(Set(seen.map(\.id)).count > pool / 2)
        #expect(!game.isOut(game.first))
        #expect(game.finishCard(for: game.first.id) != nil)
        #expect(game.play() != nil)
    }

    @Test func withoutAPlanItIsStillOneAMonth() {
        var game = makeGame()
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        let pending = game.redraw(game.first.id)!
        game.flip(person: game.first.id, deck: pending.deck)
        #expect(!game.canRedraw(game.first.id))
        #expect(game.redraw(game.first.id) == nil)
        #expect(game.canRedraw(game.first.id, entitled: true))
    }

    /// The only card left is the one just redrawn, so it has to come back rather than leave a dead button.
    @Test func aSettingChangeAfterARedrawNeverStrandsThem() {
        let plain = cards.first { $0.id == "dd-haircut" }!
        var inPerson = cards.first { $0.id == "dd-outfit" }!
        inPerson.needsInPerson = true
        var tried = 0
        for seed in UInt64(0)..<20 {
            var game = makeGame(living: .yes, obstacle: nil, seed: seed, library: [plain, inPerson])
            game.flip(person: game.first.id, deck: .dumbDecisions)
            guard game.state.openCard(for: game.first.id)?.cardID == plain.id else { continue }
            tried += 1
            game.redraw(game.first.id, entitled: true)
            game.setAnswers(age: game.state.age, living: .no, obstacle: nil, couple: false)
            #expect(game.canFlip(game.first))
            #expect(game.flip(person: game.first.id, deck: .dumbDecisions)?.id == plain.id)
        }
        #expect(tried > 0)
    }
}

struct OlderSaveTests {
    /// The shape saved before this change: a date banked ahead per person, and no "back" mark on deals.
    @Test func cardsAndStreakAreStillThere() throws {
        var game = makeGame(who: .both)
        game.play()
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        game.redraw(game.first.id)
        game.state.streak.count = 7
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(game.state)) as? [String: Any])
        var people = try #require(json["people"] as? [[String: Any]])
        people[0]["coveredThrough"] = ["number": game.state.schedule.nextDue!.number + 7]
        json["people"] = people
        let data = try JSONSerialization.data(withJSONObject: json)

        let old = try JSONDecoder().decode(GameState.self, from: data)
        #expect(old.finds == game.state.finds)
        #expect(old.streak.count == 7)
        #expect(old.people == game.state.people)
    }
}
