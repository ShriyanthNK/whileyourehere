import UserNotifications

struct PlannedReminder: Equatable {
    var title: String
    var body: String
    var fireDate: Date
}

enum ReminderBuilder {
    /// The one reminder for a due date, never one per person.
    /// `locked` means new cards need a plan, so only a card already open is worth a nudge.
    static func plan(_ game: Game, locked: Bool = false) -> PlannedReminder? {
        let state = game.state
        guard state.reminders, state.setup.step == .done, let due = game.reminderDue,
              let fire = ReminderPlan.fireDate(due: due, pace: state.schedule.pace,
                                               now: game.clock.now(), zone: game.clock.zone())
        else { return nil }
        let title = "Your card’s due \(due.weekdayName)"
        let waiting = state.openCards.filter { card in state.activePeople.contains { $0.id == card.personID } }
        if waiting.count > 1 {
            return PlannedReminder(title: title, body: "A few cards are waiting. Any one of them counts.", fireDate: fire)
        }
        if let open = waiting.first, let person = state.person(open.personID), let card = game.dealer.card(open.cardID) {
            // A Deep card says nothing about its topic: this can show on a lock screen.
            let body = card.level == .deep ? "" : CardText.fill(card.reminder, name: person.name, pronoun: person.pronoun)
            return PlannedReminder(title: title, body: body, fireDate: fire)
        }
        guard !locked, let person = upcoming(game) else { return nil }
        return PlannedReminder(title: title, body: "\(person.name)’s mystery card is waiting.", fireDate: fire)
    }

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

    static func sync(_ plan: PlannedReminder?, zone: TimeZone) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let plan else { return }
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.body
        content.sound = .default
        let parts = LocalDay.calendar(zone).dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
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
