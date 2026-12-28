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

/// An open card has its own quicker clock: next evening, talk day, a week on, then quiet.
struct OpenCardNudgeTests {
    let zone = TimeZone(identifier: "America/Chicago")!

    @Test func threeNudgesCountedFromTheFlip() {
        // Monday, talking on Sundays.
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.state.reminders = true
        game.setSchedule(pace: .weekly, talkDay: 1)
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        let flipped = time.clock.today
        let plan = ReminderBuilder.plan(game)
        let zone = game.clock.zone()
        #expect(plan.map(\.fireDate) == [flipped.adding(1).date(hour: 18, in: zone),
                                          flipped.adding(6).date(hour: 12, in: zone),
                                          flipped.adding(13).date(hour: 18, in: zone)])
        #expect(plan.map(\.title) == ["Ask Mom today?", "Talking to Mom today?", "Mom’s card can wait"])
        // The clock runs from the flip, not from whenever the app was last open.
        time.advance(days: 3)
        game.refresh()
        #expect(ReminderBuilder.plan(game).map(\.fireDate) == Array(plan.map(\.fireDate).dropFirst()))
    }

    @Test func aCardSavedBeforeThisGetsADayOnce() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        game.state.openCards[0].day = nil
        game.refresh()
        let day = game.state.openCards[0].day
        #expect(day == time.clock.today)
        time.advance(days: 2)
        game.refresh()
        #expect(game.state.openCards[0].day == day)
    }
}
