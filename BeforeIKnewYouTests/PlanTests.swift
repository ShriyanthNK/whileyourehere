import Foundation
import Testing
@testable import BeforeIKnewYou

struct FreeCardTests {
    @Test func oneCardIsFreeThenNewCardsNeedAPlan() {
        var game = makeGame(who: .both)
        #expect(!game.needsPlan(forCardFor: game.first.id, entitled: false))
        #expect(!game.needsPlanToAddSomeone(entitled: false))
        game.play()
        #expect(game.needsPlan(forCardFor: game.first.id, entitled: false))
        // One in total, not one each.
        #expect(game.needsPlan(forCardFor: game.state.activePeople[1].id, entitled: false))
        #expect(game.needsPlanToAddSomeone(entitled: false))
        #expect(!game.needsPlan(forCardFor: game.first.id, entitled: true))
    }

    @Test func removingSomeoneDoesNotGiveTheFreeCardBack() {
        var game = makeGame(who: .both)
        game.play()
        game.removePerson(game.first.id)
        #expect(game.needsPlan(forCardFor: game.first.id, entitled: false))
    }

    @Test func theRedrawStaysFree() {
        var game = makeGame()
        let deck = game.randomOpenDeck(game.first)!
        game.flip(person: game.first.id, deck: deck)
        let pending = game.redraw(game.first.id)!
        #expect(!game.needsPlan(forCardFor: game.first.id, entitled: false))
        #expect(game.flip(person: game.first.id, deck: pending.deck) != nil)
        #expect(game.needsPlan(forCardFor: game.first.id, entitled: false))
    }

    @Test func withoutAPlanOnlyAnOpenCardIsNudged() {
        var game = makeGame()
        game.state.reminders = true
        #expect(ReminderBuilder.plan(game, locked: true).isEmpty)
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        #expect(!ReminderBuilder.plan(game, locked: true).isEmpty)
        game.finishCard(for: game.first.id)
        // Then two follow-ups, days apart, and nothing after.
        let after = ReminderBuilder.plan(game, locked: true)
        #expect(after.map(\.title) == ["You can’t ask Mom forever", "Someday you’ll wish you’d asked"])
        #expect(after.map(\.fireDate) == after.map(\.fireDate).sorted())
    }
}

struct PlanStatusTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func paid(expiresIn days: Double, renews: Bool = true) -> PlanStatus {
        PlanStatus(kind: .yearly, expires: now.addingTimeInterval(days * 86_400), willRenew: renews)
    }

    @Test func offlineKeepsAPaidPlan() {
        let cached = paid(expiresIn: 30)
        #expect(PlanStatus.resolve(live: nil, answered: false, cached: cached, now: now) == cached)
        // A renewal that couldn't be checked yet.
        #expect(PlanStatus.resolve(live: nil, answered: false, cached: paid(expiresIn: -3), now: now) != nil)
        #expect(PlanStatus.resolve(live: nil, answered: false, cached: paid(expiresIn: -8), now: now) == nil)
    }

    @Test func aCancelledPlanEndsOnItsDate() {
        #expect(PlanStatus.resolve(live: nil, answered: false, cached: paid(expiresIn: -1, renews: false), now: now) == nil)
    }

    @Test func whenAppleSaysNoThatIsTheAnswer() {
        #expect(PlanStatus.resolve(live: nil, answered: true, cached: paid(expiresIn: 30), now: now) == nil)
    }

    @Test func savingComesFromTheRealPrices() {
        #expect(Offer.saving(yearly: 39.99, monthly: 7.99) == 58)
        #expect(Offer.saving(yearly: 95.88, monthly: 7.99) == nil)
        #expect(Offer.saving(yearly: 100, monthly: 7.99) == nil)
    }

    @Test func theTrialWarningIsTwoDaysBeforeTheCharge() {
        let start = TestClock(2026, 12, 7)
        let end = LocalDay(year: 2026, month: 12, day: 21).date(hour: 15, in: start.zone)
        let notice = TrialNotice.date(expires: end, zone: start.zone)
        #expect(LocalDay(notice, in: start.zone) == LocalDay(year: 2026, month: 12, day: 19))
    }
}
