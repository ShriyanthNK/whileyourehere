import Foundation
import Testing
@testable import BeforeIKnewYou

/// Everyone has their own card, and there's one due date and one streak between them.
struct PerPersonTests {
    let monday = LocalDay(year: 2026, month: 12, day: 7)

    /// A game with `count` people where the first find is already up, on Tuesday the 8th.
    private func household(_ count: Int, clock time: TestClock) -> Game {
        var game = makeGame(who: count == 1 ? .mom : .both, clock: time)
        for i in 0..<max(0, count - 2) { game.addPerson(kind: .other, name: "Extra \(i)", world: .fridge, pronoun: .they) }
        game.play()
        time.advance(days: 1)
        return game
    }

    private func flipAll(_ game: inout Game) {
        for person in game.state.activePeople {
            game.flip(person: person.id, deck: game.randomOpenDeck(person) ?? .loveStory)
        }
    }

    @Test func onlyTheFirstPersonHasACardUntilAFindGoesUp() {
        var game = makeGame(who: .both)
        let dad = game.state.activePeople[1]
        #expect(game.canFlip(game.first))
        #expect(!game.canFlip(dad))
        game.play()
        #expect(game.canFlip(dad))
    }

    @Test(arguments: [2, 4])
    func severalCardsCanBeOpen(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = household(count, clock: time)
        flipAll(&game)
        #expect(game.state.openCards.count == count)
        flipAll(&game)
        #expect(game.state.openCards.count == count, "never two for one person")
    }

    @Test(arguments: [2, 4])
    func oneDoneIsEnoughAndTheRestJustWait(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = household(count, clock: time)
        flipAll(&game)
        let other = game.state.activePeople[1].id
        game.finishCard(for: other)
        // Dad's card counts toward the date Mom already did, so it adds nothing.
        #expect(game.state.streak.count == 1)
        #expect(game.state.finds.count == 2)
        time.set(monday.adding(7))
        game.refresh()
        #expect(!game.state.streak.paused)
        #expect(game.state.openCards.allSatisfy { $0.missed != true })
        #expect(game.state.openCards.count == count - 1)
    }

    @Test(arguments: [1, 2, 4])
    func noneDonePausesAndAnyCardResumes(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = household(count, clock: time)
        flipAll(&game)
        time.set(game.state.schedule.nextDue!.adding(8))
        game.refresh()
        #expect(game.state.streak.paused)
        #expect(game.state.openCards.allSatisfy { $0.missed == true })
        game.finishCard(for: game.state.openCards.last!.personID)
        #expect(!game.state.streak.paused)
        #expect(game.state.streak.count == 2)
        #expect(game.state.openCards.allSatisfy { $0.missed != true })
    }

    @Test func finishingOnlyHoldsUpThatPerson() {
        let time = TestClock(2026, 12, 7)
        var game = household(2, clock: time)
        let dad = game.state.activePeople[1]
        game.flip(person: dad.id, deck: game.randomOpenDeck(dad)!)
        game.finishCard(for: dad.id)
        #expect(!game.canFlip(game.state.activePeople[1]))
        #expect(game.canFlip(game.first))
    }

    @Test(arguments: [2, 4])
    func changingPaceKeepsADoneDateDone(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = household(count, clock: time)
        game.setSchedule(pace: .biweekly, talkDay: 6)
        #expect(game.state.streak.count == 1)
        flipAll(&game)
        game.finishCard(for: game.state.activePeople[1].id)
        #expect(game.state.streak.count == 1)
    }

    @Test(arguments: [2, 4])
    func removingSomeoneClosesOnlyTheirCard(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = household(count, clock: time)
        flipAll(&game)
        let gone = game.first.id
        game.removePerson(gone)
        #expect(game.state.openCards.count == count - 1)
        #expect(game.state.openCard(for: gone) == nil)
    }

    @Test func opensOnTheCardFlippedFirst() {
        let time = TestClock(2026, 12, 7)
        var game = household(2, clock: time)
        let mom = game.first, dad = game.state.activePeople[1]
        game.flip(person: dad.id, deck: game.randomOpenDeck(dad)!)
        game.flip(person: mom.id, deck: game.randomOpenDeck(mom)!)
        #expect(game.openingPerson?.id == dad.id)
    }

    @Test(arguments: [2, 4])
    func oneReminderForTheDateAndAFriendlyLineForSeveral(count: Int) {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(who: .both, clock: time)
        for i in 0..<max(0, count - 2) { game.addPerson(kind: .other, name: "Extra \(i)", world: .fridge, pronoun: .they) }
        game.state.reminders = true
        game.play()
        time.advance(days: 1)
        // This date has its card, so the reminder is for the next one.
        #expect(game.reminderDue == monday.adding(13))
        flipAll(&game)
        #expect(ReminderBuilder.plan(game)?.body == "A few cards are waiting. Any one of them counts.")
    }

    @Test func anOlderSaveKeepsItsOpenCard() {
        let time = TestClock(2026, 12, 7)
        var old = makeGame(clock: time)
        let card = old.flip(person: old.first.id, deck: .loveStory)!
        var state = old.state
        state.open = state.openCards.first
        state.flipped = nil
        let game = Game(state: state, cards: cards, clock: time.clock)
        #expect(game.state.openCards.map(\.cardID) == [card.id])
        #expect(game.state.open == nil)
    }
}
