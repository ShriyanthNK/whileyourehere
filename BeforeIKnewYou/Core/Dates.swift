import Foundation

/// Due dates. Everything is counted in calendar days, so daylight saving never matters.
enum DueDates {
    static func weekdays(pace: Pace, talkDay: Int) -> [Int] {
        pace == .twiceWeekly ? [talkDay, (talkDay - 1 + 3) % 7 + 1] : [talkDay]
    }

    private static func next(weekdays: [Int], onOrAfter day: LocalDay) -> LocalDay {
        var candidate = day
        while !weekdays.contains(candidate.weekday) { candidate = candidate.adding(1) }
        return candidate
    }

    /// How long is left, for someone with no usual talk day.
    static func countdown(_ days: Int) -> String {
        switch days {
        case 0: "today"
        case 1: "tomorrow"
        case 7: "in a week"
        case 14: "in 2 weeks"
        default: "in \(days) days"
        }
    }

    /// The first due date after setup or after a change of pace or day.
    static func first(pace: Pace, talkDay: Int?, from today: LocalDay) -> LocalDay {
        guard let talkDay else {
            return today.adding(pace == .twiceWeekly ? 3 : Int(pace.periodDays))
        }
        return next(weekdays: weekdays(pace: pace, talkDay: talkDay), onOrAfter: today.adding(2))
    }

    /// The due date that follows `due` on the schedule.
    static func following(_ due: LocalDay, pace: Pace, talkDay: Int?) -> LocalDay {
        switch pace {
        case .twiceWeekly:
            guard let talkDay else { return due.adding(3) }
            return next(weekdays: weekdays(pace: pace, talkDay: talkDay), onOrAfter: due.adding(1))
        case .weekly: return due.adding(7)
        case .biweekly: return due.adding(14)
        }
    }

    /// The next due date once a card due on `due` is finished today.
    static func afterFinishing(due: LocalDay, today: LocalDay, pace: Pace, talkDay: Int?) -> LocalDay {
        guard talkDay != nil else { return first(pace: pace, talkDay: nil, from: today) }
        var nextDue = following(due, pace: pace, talkDay: talkDay)
        if today > due {
            while nextDue < today.adding(2) { nextDue = following(nextDue, pace: pace, talkDay: talkDay) }
        }
        return nextDue
    }
}

/// When a card's one reminder goes off.
enum ReminderPlan {
    /// The one second ask, for someone who said no on our screen. It waits for a find, and never
    /// shares a day with the review ask.
    static func asksAgain(finds: Int, declined: Bool, askedBefore: Bool, remindersOn: Bool,
                          findToday: Bool, reviewToday: Bool) -> Bool {
        declined && !askedBefore && !remindersOn && finds >= 4 && findToday && !reviewToday
    }

    static func fireDate(due: LocalDay, pace: Pace, now: Date, zone: TimeZone) -> Date? {
        let early = due.adding(pace == .twiceWeekly ? -1 : -2).date(hour: 18, in: zone)
        if early > now { return early }
        let noon = due.date(hour: 12, in: zone)
        return noon > now ? noon : nil
    }
}

/// When to call Apple's review request. No screen of ours comes first.
enum ReviewPolicy {
    struct Moment {
        var finds: Int
        var cardWasSkipped: Bool
        var cardWasLate: Bool
        var cardWasDeep: Bool
        var endedSeason: Bool
        var today: LocalDay
        var reminderScreenDay: LocalDay?
        var secondReminderAskDay: LocalDay?
        var lastAsk: LocalDay?
    }

    static func shouldAsk(_ m: Moment) -> Bool {
        if m.cardWasSkipped || m.cardWasLate || m.cardWasDeep { return false }
        if m.today == m.reminderScreenDay || m.today == m.secondReminderAskDay { return false }
        guard let lastAsk = m.lastAsk else { return m.finds >= 2 }
        return m.endedSeason && m.today - lastAsk >= 60
    }
}
