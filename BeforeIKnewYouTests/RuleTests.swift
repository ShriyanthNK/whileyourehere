import Foundation
import Testing
@testable import BeforeIKnewYou

struct DealingTests {
    @Test func firstCardIsLightTextableAndMatchesTheObstacle() {
        for obstacle in [Obstacle.awkward, .unsure, .busy, .distant] {
            for seed in UInt64(0)..<30 {
                var game = makeGame(obstacle: obstacle, seed: seed)
                let card = game.play()!
                #expect(card.level == .light && card.worksByText)
                #expect(card.firstCardFor.contains(obstacle))
            }
        }
    }

    @Test func flipRecordsTheOpenCardAndASecondFlipDoesNothing() {
        var game = makeGame()
        let card = game.flip(person: game.first.id, deck: .loveStory)!
        #expect(game.state.openCards.map(\.cardID) == [card.id])
        #expect(game.flip(person: game.first.id, deck: .dumbDecisions) == nil)
        #expect(game.state.openCards.map(\.cardID) == [card.id])
    }

    @Test func skippedAnswersUseTheSafestDefault() {
        let game = makeGame(age: nil, living: nil, obstacle: nil)
        let pool = game.dealer.unused(game.first, game.state)
        #expect(pool.allSatisfy { $0.ages.contains(.teen) && !$0.needsInPerson && !$0.aboutCouple })
    }

    @Test func coupleCardsNeedTheSetting() {
        #expect(makeGame(who: .both).dealer.unused(makeGame(who: .both).first, makeGame(who: .both).state).contains { $0.aboutCouple } == false)
        let on = makeGame(who: .both, couple: true)
        #expect(on.dealer.unused(on.first, on.state).contains { $0.aboutCouple })
    }

    @Test func noRepeatForOnePersonButTheOtherCanHaveIt() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(who: .both, couple: true, clock: time)
        var seen: [String] = []
        while let card = game.play() {
            seen.append(card.id)
            time.advance(days: 1)
        }
        #expect(Set(seen).count == seen.count)
        #expect(seen.count == 171)
        #expect(game.isOut(game.first))
        let dad = game.state.activePeople[1]
        #expect(game.dealer.unused(dad, game.state).count == 171)
    }
}

struct LevelTests {
    @Test func seasonOneHasExactlyOneDeepThirdOrFourth() {
        for seed in UInt64(0)..<200 {
            let time = TestClock(2026, 12, 7)
            var game = makeGame(seed: seed, clock: time)
            var levels: [Level] = []
            for _ in 0..<4 { levels.append(game.play()!.level); time.advance(days: 1) }
            #expect(levels[0] == .light)
            #expect(levels[1] != .deep)
            #expect(levels.count { $0 == .deep } == 1, "\(levels)")
        }
    }

    /// With enough cards in every deck, the mix is exact.
    @Test func eightCardSeasonIsThreeThreeTwo() {
        let roomy = (0..<2).flatMap { copy in
            cards.map { card in var c = card; c.id += "-\(copy)"; return c }
        }
        for seed in UInt64(0)..<60 {
            let time = TestClock(2026, 12, 7)
            var game = makeGame(seed: seed, clock: time, library: roomy)
            for _ in 0..<4 { game.play(); time.advance(days: 1) }
            for _ in 0..<3 {
                var levels: [Level] = []
                for _ in 0..<8 { levels.append(game.play()!.level); time.advance(days: 1) }
                #expect(levels.count { $0 == .light } == 3, "\(levels)")
                #expect(levels.count { $0 == .real } == 3, "\(levels)")
                #expect(levels.count { $0 == .deep } == 2, "\(levels)")
                #expect(zip(levels, levels.dropFirst()).contains { $0 == .deep && $1 == .deep } == false)
            }
        }
    }

    @Test func deepButtonOnlyAfterTheSecondCard() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        #expect(game.dealer.deepAllowed(game.first, game.state) == false)
        game.play(); time.advance(days: 1)
        #expect(game.dealer.deepAllowed(game.first, game.state) == false)
        game.play(); time.advance(days: 1)
        #expect(game.dealer.deepAllowed(game.first, game.state))
        #expect(game.play(wantDeep: true)?.level == .deep)
        time.advance(days: 1)
        #expect(game.dealer.deepAllowed(game.first, game.state) == false)
    }
}

struct DeckTests {
    @Test func aUsedDeckLocksUntilTheOthersArePlayed() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        var used: [Deck] = []
        for _ in 0..<3 { used.append(game.play()!.deck); time.advance(days: 1) }
        #expect(Set(used).count == 3)
        let open = game.dealer.openDecks(game.first, game.state)
        // With nine decks, only the one just used is locked after the third.
        #expect(open.count == Deck.allCases.count - 1)
        #expect(open.contains(used[2]) == false)
    }
}

struct RedrawTests {
    @Test func oneAMonthNeverDeepAndTheOldCardNeverReturns() {
        for seed in UInt64(0)..<50 {
            let time = TestClock(2026, 12, 7)
            var game = makeGame(seed: seed, clock: time)
            game.play(); time.advance(days: 1)
            game.play(); time.advance(days: 1)
            let old = game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!, wantDeep: true)!
            let due = game.state.schedule.nextDue
            #expect(game.canRedraw(game.first.id))
            let pending = game.redraw(game.first.id)!
            #expect(game.state.openCards.isEmpty)
            #expect(game.state.schedule.nextDue == due)
            let new = game.flip(person: pending.personID, deck: pending.deck, wantDeep: true)!
            #expect(new.id != old.id)
            #expect(new.level != .deep)
            #expect(game.redrawsLeft == 0)
            #expect(game.canRedraw(game.first.id) == false)
            #expect(game.dealer.unused(game.first, game.state).contains { $0.id == old.id } == false)
        }
    }

    @Test func comesBackNextMonth() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.flip(person: game.first.id, deck: .loveStory)
        let pending = game.redraw(game.first.id)!
        game.flip(person: pending.personID, deck: pending.deck)
        time.set(LocalDay(year: 2027, month: 1, day: 1))
        #expect(game.redrawsLeft == 1)
    }
}

struct SeasonTests {
    @Test func seasonOneIsFourCardsThenEight() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        #expect(game.dealer.seasonLength(game.first, game.state) == 4)
        for _ in 0..<3 { game.play(); time.advance(days: 1) }
        #expect(game.seasonToCelebrate == nil)
        game.play()
        #expect(game.seasonToCelebrate?.id == game.first.id)
        game.markCelebrated(game.first.id)
        #expect(game.seasonToCelebrate == nil)
        game.startNextSeason(game.first.id)
        #expect(game.first.season == 2)
        #expect(game.dealer.seasonLength(game.first, game.state) == 8)
        #expect(game.first.finishedThisSeason == 0)
    }

    @Test func lastSeasonShrinksToWhatIsLeft() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(who: .both, couple: true, clock: time)
        game.removePerson(game.state.activePeople[1].id)
        let total = game.dealer.unused(game.first, game.state).count
        var lengths: [Int] = []
        while game.play() != nil {
            time.advance(days: 1)
            if let person = game.seasonToCelebrate {
                lengths.append(person.finishedThisSeason)
                game.markCelebrated(person.id)
                game.startNextSeason(person.id)
            }
        }
        // Every card: the last season only has what's left over.
        let rest = total - 4
        #expect(lengths == [4] + Array(repeating: 8, count: rest / 8) + (rest % 8 > 0 ? [rest % 8] : []))
    }

    @Test func turningASettingOffShortensTheSeason() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(who: .both, couple: true, clock: time)
        for _ in 0..<20 {
            game.play()
            time.advance(days: 1)
            if let p = game.seasonToCelebrate { game.markCelebrated(p.id); game.startNextSeason(p.id) }
        }
        game.setAnswers(age: .twenties, living: .no, obstacle: nil, couple: false)
        let left = game.dealer.remaining(game.first, game.state).count
        #expect(game.dealer.seasonLength(game.first, game.state) == min(8, game.first.finishedThisSeason + left))
    }
}

struct DateTests {
    let monday = LocalDay(year: 2026, month: 12, day: 7)

    @Test func calendarMath() {
        #expect(monday.weekday == 2)
        #expect(monday.parts.day == 7)
        #expect(monday.adding(25) == LocalDay(year: 2027, month: 1, day: 1))
    }

    @Test func firstDueIsAtLeastTwoDaysAway() {
        // Sunday is the default talk day.
        #expect(DueDates.first(pace: .weekly, talkDay: 1, from: monday) == monday.adding(6))
        #expect(DueDates.first(pace: .weekly, talkDay: 3, from: monday) == monday.adding(8))
        #expect(DueDates.first(pace: .weekly, talkDay: 4, from: monday) == monday.adding(2))
    }

    @Test func pacesAdvance() {
        let sunday = monday.adding(6)
        #expect(DueDates.following(sunday, pace: .weekly, talkDay: 1) == sunday.adding(7))
        #expect(DueDates.following(sunday, pace: .biweekly, talkDay: 1) == sunday.adding(14))
        let wednesday = DueDates.following(sunday, pace: .twiceWeekly, talkDay: 1)
        #expect(wednesday == sunday.adding(3))
        #expect(DueDates.following(wednesday, pace: .twiceWeekly, talkDay: 1) == sunday.adding(7))
    }

    @Test func itVariesCountsFromTheFinish() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.setSchedule(pace: .weekly, talkDay: nil)
        time.advance(days: 2)
        game.play()
        #expect(game.due(for: game.first) == monday.adding(9))
    }

    @Test(arguments: Pace.allCases)
    func onTimeFinishKeepsTheStreakAtEveryPace(pace: Pace) {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(pace: pace, clock: time)
        for count in 1...6 {
            // Late on the due day itself.
            time.set(game.due(for: game.first)!, hour: 23)
            game.play()
            #expect(game.state.streak.count == count)
            #expect(game.state.streak.paused == false)
            #expect(game.due(for: game.first)! > time.today)
            if let p = game.seasonToCelebrate { game.markCelebrated(p.id); game.startNextSeason(p.id) }
        }
    }

    @Test func nextCardOpensTheDayAfterFinishingEarly() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.play()
        #expect(game.canFlip(game.first) == false)
        time.set(time.today.adding(1), hour: 0)
        #expect(game.canFlip(game.first))
        #expect(game.due(for: game.first) == monday.adding(13))
    }

    @Test func missedCardPausesAndLateFinishResumes() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        game.play(); time.advance(days: 1)
        game.flip(person: game.first.id, deck: game.randomOpenDeck(game.first)!)
        // Their second card counts toward the date after the one already done.
        let due = game.due(for: game.first)!
        time.set(due.adding(1))
        game.refresh()
        #expect(game.cardIsMissed(game.first.id))
        #expect(game.state.streak.paused)
        #expect(game.state.streak.count == 1)
        game.finishCard(for: game.first.id)
        #expect(game.state.streak.count == 2)
        #expect(game.state.streak.paused == false)
        #expect(game.due(for: game.first)! > time.today)
    }

    @Test func slowerPaceIsOfferedOnceAfterTwoMisses() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        time.advance(days: 14)
        game.refresh()
        #expect(game.state.paceOfferShowing)
        game.answerPaceOffer(slowDown: true)
        #expect(game.state.schedule.pace == .biweekly)
        time.advance(days: 60)
        game.refresh()
        #expect(game.state.paceOfferShowing == false)
    }

    @Test func changingPaceKeepsTheStreakAndMovesTheDate() {
        var game = makeGame()
        game.play()
        game.setSchedule(pace: .twiceWeekly, talkDay: 6)
        #expect(game.state.streak.count == 1)
        #expect(game.state.schedule.nextDue!.weekday == 6 || game.state.schedule.nextDue!.weekday == 2)
    }

    @Test func daylightSavingNeverCostsTheStreak() {
        // US clocks jump forward on 14 March 2027, a Sunday.
        let time = TestClock(2027, 3, 8)
        var game = makeGame(clock: time)
        time.set(game.state.schedule.nextDue!, hour: 23)
        game.play()
        #expect(game.state.streak.paused == false)
        #expect(game.due(for: game.first) == LocalDay(year: 2027, month: 3, day: 21))
    }

    @Test func flyingEastNeverCostsTheStreak() {
        let time = TestClock(2026, 12, 7)
        var game = makeGame(clock: time)
        let due = game.state.schedule.nextDue!
        game.flip(person: game.first.id, deck: .loveStory)
        // 9 pm in Chicago on the due day is already the next morning in Tokyo.
        time.set(due, hour: 21)
        time.zone = TimeZone(identifier: "Asia/Tokyo")!
        game.refresh()
        #expect(game.state.streak.paused == false)
        game.finishCard(for: game.first.id)
        #expect(game.state.streak.missedInRow == 0)
        #expect(game.state.streak.count == 1)
    }

    @Test func removingSomeoneClosesTheirCardWithoutHurtingTheStreak() {
        var game = makeGame(who: .both)
        game.play()
        let time = TestClock(2026, 12, 8)
        game.clock = time.clock
        let mom = game.first.id
        game.flip(person: mom, deck: game.randomOpenDeck(game.first)!)
        game.removePerson(mom)
        #expect(game.state.openCards.isEmpty)
        #expect(game.state.streak.count == 1 && game.state.streak.paused == false)
        #expect(game.state.finds.count == 1)
    }

    @Test func quietAfterThreePeriods() {
        let time = TestClock(2026, 12, 7)
        let game = makeGame(who: .both, clock: time)
        let dad = game.state.activePeople[1]
        time.advance(days: 20)
        #expect(game.quietWeeks(dad) == nil)
        time.advance(days: 1)
        #expect(game.quietWeeks(dad) == 3)
    }
}

struct ReminderTests {
    let due = LocalDay(year: 2026, month: 12, day: 13)

    func fire(_ pace: Pace, day: Int, hour: Int) -> Date? {
        let now = LocalDay(year: 2026, month: 12, day: day).date(hour: hour, in: chicago)
        return ReminderPlan.fireDate(due: due, pace: pace, now: now, zone: chicago)
    }

    @Test func twoDaysBeforeAtSix() {
        #expect(fire(.weekly, day: 7, hour: 9) == due.adding(-2).date(hour: 18, in: chicago))
        #expect(fire(.biweekly, day: 7, hour: 9) == due.adding(-2).date(hour: 18, in: chicago))
        #expect(fire(.twiceWeekly, day: 7, hour: 9) == due.adding(-1).date(hour: 18, in: chicago))
    }

    @Test func fallsBackToNoonThenNothing() {
        #expect(fire(.weekly, day: 12, hour: 9) == due.date(hour: 12, in: chicago))
        #expect(fire(.weekly, day: 13, hour: 13) == nil)
    }
}

struct ReviewTests {
    func moment(finds: Int = 2, skipped: Bool = false, late: Bool = false, deep: Bool = false,
                ended: Bool = false, lastAskDaysAgo: Int? = nil, reminderToday: Bool = false,
                secondReminderToday: Bool = false) -> Bool {
        let today = LocalDay(year: 2027, month: 3, day: 1)
        return ReviewPolicy.shouldAsk(.init(
            finds: finds, cardWasSkipped: skipped, cardWasLate: late, cardWasDeep: deep, endedSeason: ended,
            today: today, reminderScreenDay: reminderToday ? today : nil,
            secondReminderAskDay: secondReminderToday ? today : nil,
            lastAsk: lastAskDaysAgo.map { today.adding(-$0) }))
    }

    @Test func firstAskIsAfterTheSecondFind() {
        #expect(moment(finds: 1) == false)
        #expect(moment(finds: 2))
        #expect(moment(finds: 3), "A bad second find waits for the next good one")
    }

    @Test func neverAfterASkippedLateOrDeepCard() {
        #expect(moment(skipped: true) == false)
        #expect(moment(late: true) == false)
        #expect(moment(deep: true) == false)
    }

    @Test func neverOnTheSameDayAsEitherNotificationAsk() {
        #expect(moment(reminderToday: true) == false)
        #expect(moment(secondReminderToday: true) == false)
    }

    @Test func laterOnlyAtSeasonEndAndSixtyDaysApart() {
        #expect(moment(lastAskDaysAgo: 90) == false)
        #expect(moment(ended: true, lastAskDaysAgo: 59) == false)
        #expect(moment(ended: true, lastAskDaysAgo: 60))
    }
}

struct SeasonShareTests {
    @Test func headlineNeverNamesThem() {
        #expect(SeasonShare.headline(count: 4, kind: .mom) == "4 things I never knew about my mom")
        #expect(SeasonShare.headline(count: 1, kind: .other) == "1 thing I never knew about someone close to me")
    }

    @Test func realNamesAreSwappedOutOfChosenWords() {
        let linda = Person(kind: .mom, name: "Linda", world: .fridge, pronoun: .she, addedDay: LocalDay(year: 2027, month: 1, day: 1))
        #expect(SeasonShare.scrub("linda’s first car", people: [linda]) == "Mom’s first car")
        #expect(SeasonShare.scrub("Met in Lindale", people: [linda]) == "Met in Lindale")
    }
}

struct CountdownTests {
    /// With no talk day, naming a weekday reads as if the app picked one.
    @Test func noTalkDayCountsDaysInsteadOfNamingOne() {
        #expect(DueDates.countdown(0) == "today")
        #expect(DueDates.countdown(1) == "tomorrow")
        #expect(DueDates.countdown(3) == "in 3 days")
        #expect(DueDates.countdown(7) == "in a week")
        #expect(DueDates.countdown(14) == "in 2 weeks")
        #expect(DueDates.countdown(10) == "in 10 days")
    }
}

struct SecondReminderAskTests {
    func due(finds: Int = 4, declined: Bool = true, asked: Bool = false, on: Bool = false,
             findToday: Bool = true, reviewToday: Bool = false) -> Bool {
        ReminderPlan.asksAgain(finds: finds, declined: declined, askedBefore: asked, remindersOn: on,
                               findToday: findToday, reviewToday: reviewToday)
    }

    @Test func onceAfterTheFourthFindForSomeoneWhoSaidNo() {
        #expect(due())
        #expect(due(finds: 3) == false)
        #expect(due(declined: false) == false)
        #expect(due(asked: true) == false)
        #expect(due(on: true) == false)
    }

    @Test func aReviewTheSameDayPushesItToTheNextFind() {
        #expect(due(reviewToday: true) == false)
        #expect(due(finds: 5, findToday: false) == false)
        #expect(due(finds: 5))
    }
}

struct ReminderDropTests {
    let phone = DropTimeline.Layout(restTop: 68, targetTop: 560, height: 70, screenHeight: 874)
    var times: [Double] { stride(from: 0, through: DropTimeline.end, by: 1.0 / 120).map { $0 } }

    @Test func theBoxStartsOffScreenAndEndsExactlyOnItsSpot() {
        #expect(DropTimeline.boxTop(0, phone) <= -phone.height)
        #expect(DropTimeline.boxTop(0.5, phone) == phone.restTop)
        #expect(DropTimeline.boxTop(DropTimeline.end, phone) == phone.targetTop)
    }

    @Test func theBlueEdgeStaysBehindTheBoxWhileItPulls() {
        for t in times where t >= DropTimeline.pullStart + DropTimeline.lift && t <= DropTimeline.pullEnd {
            let top = DropTimeline.boxTop(t, phone), edge = DropTimeline.edge(t, phone)
            #expect(edge >= top && edge <= top + phone.height, "gap at \(t)")
        }
    }

    @Test func nothingJumps() {
        for (a, b) in zip(times, times.dropFirst()) {
            #expect(abs(DropTimeline.boxTop(b, phone) - DropTimeline.boxTop(a, phone)) < 45, "box at \(b)")
            #expect(abs(DropTimeline.edge(b, phone) - DropTimeline.edge(a, phone)) < 75, "edge at \(b)")
        }
    }

    @Test func thePageIsWholeAndEverythingIsInPlaceAtTheEnd() {
        #expect(DropTimeline.edge(DropTimeline.end, phone) >= phone.screenHeight)
        #expect(DropTimeline.angle(DropTimeline.end) == 0)
        for i in 0..<3 {
            #expect(DropTimeline.card(i, DropTimeline.end) == 1)
            #expect(DropTimeline.button(i, DropTimeline.end) == 1)
        }
    }
}

struct TalkDayReminderTests {
    /// Every choice of talk day moves the one reminder to two evenings before it.
    @Test func theDayWeUsuallyTalkMovesTheReminder() {
        let zone = TimeZone(identifier: "America/Chicago")!
        let today = LocalDay(year: 2027, month: 3, day: 1)
        for talkDay in 1...7 {
            let due = DueDates.first(pace: .weekly, talkDay: talkDay, from: today)
            #expect(due.weekday == talkDay)
            let fire = ReminderPlan.fireDate(due: due, pace: .weekly, now: today.date(hour: 10, in: zone), zone: zone)
            #expect(fire == due.adding(-2).date(hour: 18, in: zone) || fire == due.date(hour: 12, in: zone))
        }
    }

    @Test func theCoupleSwitchSaysWhoItMeans() {
        #expect(CoupleTitle.text(mom: "Amma", dad: "") == "Cards about Amma and Dad as a couple")
    }
}

/// Someone your own age isn't asked about their school day as if they were your parent.
struct PeerCardTests {
    @Test func siblingsAndFriendsOnlyGetCardsThatSuitThem() {
        for relation in [Relation.sibling, .friend] {
            var game = makeGame()
            var person = game.first
            person.kind = .other
            person.relation = relation
            let pool = game.dealer.unused(person, game.state)
            #expect(pool.allSatisfy { $0.from == nil && $0.notFor?.contains(relation.rawValue) != true })
            #expect(!pool.contains { $0.id == "gu-school" })
            for obstacle in [Obstacle.awkward, .unsure, .busy, .distant] {
                #expect(pool.contains { $0.level == .light && $0.worksByText && $0.firstCardFor.contains(obstacle) })
            }
        }
    }
}
