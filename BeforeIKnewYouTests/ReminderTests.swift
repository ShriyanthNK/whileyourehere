import Foundation
import Testing
@testable import BeforeIKnewYou

/// Several nudges in different words, then quiet.
struct NudgeSeriesTests {
    private func game() -> Game {
        var game = makeGame()
        game.state.reminders = true
        return game
    }

    @Test func ignoringOneStillBringsMoreThenStops() {
        var game = game()
        game.play()
        let plan = ReminderBuilder.plan(game)
        #expect(plan.count == ReminderBuilder.limit)
        #expect(Set(plan.map(\.title)).count == plan.count)
        #expect(plan.map(\.fireDate) == plan.map(\.fireDate).sorted())
        #expect(Set(plan.map(\.fireDate)).count == plan.count)
        #expect(plan.last?.body == "This is the last nudge for a while. It’ll be here.")
    }

    @Test func noOpenCardNudgesThemToFlipOne() {
        var game = game()
        game.play()
        #expect(ReminderBuilder.plan(game).first?.body == "One card about Mom does it.")
        #expect(ReminderBuilder.plan(game).first?.title == "Keep your 1 in a row")
    }

    @Test func aDeepOpenCardNeverNamesItsTopic() {
        var game = game()
        game.play()
        let person = game.first
        game.flip(person: person.id, deck: game.randomOpenDeck(person)!)
        let card = game.dealer.card(game.state.openCards[0].cardID)!
        let topic = CardText.fill(card.reminder, name: person.name, pronoun: person.pronoun)
        game.state.openCards[0].cardID = game.dealer.unused(game.first, game.state).first { $0.level == .deep }!.id
        for reminder in ReminderBuilder.plan(game) {
            #expect(!reminder.body.contains(topic))
            let deep = game.dealer.card(game.state.openCards[0].cardID)!
            #expect(reminder.body != CardText.fill(deep.reminder, name: person.name, pronoun: person.pronoun))
        }
    }

    @Test func nothingWithRemindersOff() {
        var game = makeGame()
        game.play()
        #expect(ReminderBuilder.plan(game).isEmpty)
    }
}

/// After the free card is done, nothing changes what they can do without a plan.
struct FreeCardIsOneTests {
    @Test func noSettingOrPeopleChangeOpensASecondCard() {
        var game = makeGame(who: .both)
        game.play()
        let mom = game.first.id, dad = game.state.activePeople[1].id
        func nothingNew() {
            #expect(!game.canRedraw(mom))
            #expect(game.needsPlanToAddSomeone(entitled: false))
            for person in game.state.activePeople { #expect(game.needsPlan(forCardFor: person.id, entitled: false)) }
        }
        nothingNew()
        game.setRelation(mom, .friend)
        game.setSkipLove(mom, true)
        game.setAnswers(age: .teen, living: .yes, obstacle: .busy, couple: false)
        game.setSchedule(pace: .twiceWeekly, talkDay: nil)
        nothingNew()
        game.removePerson(dad)
        game.removePerson(mom)
        nothingNew()
        game.addPerson(kind: .mom, name: "Mom", world: .fridge, pronoun: .she)
        nothingNew()
    }
}
