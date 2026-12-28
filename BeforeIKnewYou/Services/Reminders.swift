import UserNotifications

struct PlannedReminder: Equatable {
    var title: String
    var body: String
    var fireDate: Date
}

enum ReminderBuilder {
    /// How many go out if every one is ignored. After that it's quiet until they come back.
    static let limit = 6

    /// What they'd really get if they said yes now, for showing them before they answer.
    static func preview(_ game: Game, locked: Bool) -> [PlannedReminder] {
        var yes = game
        yes.state.reminders = true
        return plan(yes, locked: locked)
    }

    /// One nudge for each coming due date, never one per person, each in different words.
    /// `locked` means new cards need a plan, so only a card already open is worth a nudge.
    static func plan(_ game: Game, locked: Bool = false) -> [PlannedReminder] {
        let state = game.state
        guard state.reminders, state.setup.step == .done else { return [] }
        let waiting = state.openCards.filter { card in state.activePeople.contains { $0.id == card.personID } }
        if !waiting.isEmpty { return openNudges(game, waiting) }
        var lines: [Line]
        var last: Line
        if locked {
            return followUps(game)
        } else if let person = upcoming(game) {
            let name = person.name
            lines = [("A card about \(name) is face down", "Flip it and see what you get to ask."),
                     ("\(name) has stories", "You haven’t heard most of them. Flip a card."),
                     ("One question for \(name)", "It could turn into a long talk. Flip it."),
                     ("Something new in \(name)’s \(person.world.placeName)", "One tap turns the card over."),
                     ("What will you get to ask \(name)?", "The only way to know is to flip.")]
            last = ("\(name)’s card can wait", "This is the last nudge for a while. It’ll be here.")
        } else {
            return []
        }
        // Each find moves the starting line on, so the first nudge isn't the same every time.
        let start = state.finds.count % lines.count
        lines = Array(lines[start...] + lines[..<start])
        if state.streak.count > 0, !state.streak.paused, let person = upcoming(game) {
            lines.insert(("Keep your \(state.streak.count) in a row", "One card about \(person.name) does it."), at: 0)
        }
        let dates = game.reminderDates(limit).compactMap {
            ReminderPlan.fireDate(due: $0, pace: state.schedule.pace, now: game.clock.now(), zone: game.clock.zone())
        }
        return dates.enumerated().map { i, date in
            let line = i == limit - 1 ? last : lines[i % lines.count]
            return PlannedReminder(title: line.title, body: line.body, fireDate: date)
        }
    }

    /// A card waiting to be asked has its own quicker clock, counted from the flip: the next
    /// evening, then their talk day, then a week later, and then quiet.
    private static func openNudges(_ game: Game, _ waiting: [OpenCard]) -> [PlannedReminder] {
        let state = game.state
        let zone = game.clock.zone()
        // With several open, the clock runs from the newest.
        let flipped = waiting.compactMap(\.day).max() ?? game.today
        var talk = flipped.adding(2)
        if let weekday = state.schedule.talkDay {
            while talk.weekday != weekday { talk = talk.adding(1) }
        } else {
            talk = flipped.adding(4)
        }
        let knowsDay = state.schedule.talkDay != nil
        let lines: [Line]
        if waiting.count > 1 {
            lines = [("\(waiting.count) cards are open", "Any one of them counts."),
                     ("Who first?", "Ask whoever you talk to next."),
                     ("Your cards can wait", "This is the last nudge for a while. They’ll be here.")]
        } else if let open = waiting.first, let person = state.person(open.personID), let card = game.dealer.card(open.cardID) {
            // A Deep card says nothing about its topic: this can show on a lock screen.
            let topic = card.level == .deep ? "Open it when you have a quiet minute."
                : CardText.fill(card.reminder, name: person.name, pronoun: person.pronoun)
            let name = person.name
            lines = [("Ask \(name) today?", topic),
                     knowsDay ? ("Talking to \(name) today?", "Your card’s ready.")
                              : ("Still holding a card about \(name)", "The words are already on it."),
                     ("\(name)’s card can wait", "This is the last nudge for a while. It’ll be here.")]
        } else {
            return []
        }
        let dates = [flipped.adding(1).date(hour: 18, in: zone),
                     talk.date(hour: knowsDay ? 12 : 18, in: zone),
                     talk.adding(7).date(hour: 18, in: zone)]
        return zip(lines, dates).compactMap { line, date in
            date > game.clock.now() ? PlannedReminder(title: line.title, body: line.body, fireDate: date) : nil
        }
    }

    /// After the free card there are two more, days after their last answer, and then nothing.
    /// Tapping one opens the plans.
    static func followUps(_ game: Game) -> [PlannedReminder] {
        guard let find = game.state.finds.last, let person = game.state.person(find.personID), !person.removed
        else { return [] }
        let name = person.name
        let lines = [(3, "You can’t ask \(name) forever", "There’s so much you haven’t heard yet."),
                     (14, "Someday you’ll wish you’d asked", "\(name) still has stories for you. Hear one while you can.")]
        return lines.compactMap { days, title, body in
            let date = find.day.adding(days).date(hour: 18, in: game.clock.zone())
            guard date > game.clock.now() else { return nil }
            return PlannedReminder(title: title, body: body, fireDate: date)
        }
    }

    private typealias Line = (title: String, body: String)

    private static func upcoming(_ game: Game) -> Person? {
        let has = { (person: Person) in !game.isOut(person) && game.isUnlocked(person) }
        let last = game.state.activePeople.first { $0.id == game.state.lastViewed }
        if let last, has(last) { return last }
        return game.state.activePeople.first(where: has)
    }
}

enum Reminders {
    private static let id = "card"
    private static let trialID = "trial"

    /// The warning before the trial charges. Passing nil takes it away, as after cancelling.
    static func syncTrial(_ notice: (body: String, fireDate: Date)?, zone: TimeZone, now: Date) {
        let center = UNUserNotificationCenter.current()
        guard let notice else {
            center.removePendingNotificationRequests(withIdentifiers: [trialID])
            return
        }
        // Once its time has passed it has either fired or been replaced by the notice in the app.
        guard notice.fireDate > now else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your free trial ends in 2 days"
        content.body = notice.body
        content.sound = .default
        let parts = LocalDay.calendar(zone).dateComponents([.year, .month, .day, .hour, .minute], from: notice.fireDate)
        center.add(UNNotificationRequest(identifier: trialID, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    static func sync(_ plan: [PlannedReminder], zone: TimeZone) {
        let center = UNUserNotificationCenter.current()
        let ids = (0..<ReminderBuilder.limit).map { "\(id)-\($0)" }
        // The bare id is the single reminder older builds scheduled.
        center.removePendingNotificationRequests(withIdentifiers: ids + [id])
        for (slot, reminder) in zip(ids, plan) {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            let parts = LocalDay.calendar(zone).dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: slot, content: content, trigger: trigger))
        }
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// iOS hasn't asked yet, so there's still a pop-up to introduce.
    static func isUndecided() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
    }

    static func isBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }
}
