import UserNotifications

struct PlannedReminder: Equatable {
    var title: String
    var body: String
    var fireDate: Date
}

enum ReminderBuilder {
    /// The one reminder for the open or upcoming card, or none.
    static func plan(_ game: Game) -> PlannedReminder? {
        let state = game.state
        guard state.reminders, state.setup.step == .done, let due = state.schedule.nextDue,
              let person = state.person(state.open?.personID ?? state.pendingRedraw?.personID) ?? upcoming(game),
              let fire = ReminderPlan.fireDate(due: due, pace: state.schedule.pace,
                                               now: game.clock.now(), zone: game.clock.zone())
        else { return nil }
        let title = "Your card’s due \(due.weekdayName)"
        guard let open = state.open, let card = game.dealer.card(open.cardID) else {
            return PlannedReminder(title: title, body: "\(person.name)’s mystery card is waiting.", fireDate: fire)
        }
        // A Deep card says nothing about its topic: this can show on a lock screen.
        let body = card.level == .deep ? "" : CardText.fill(card.reminder, name: person.name, pronoun: person.pronoun)
        return PlannedReminder(title: title, body: body, fireDate: fire)
    }

    private static func upcoming(_ game: Game) -> Person? {
        let last = game.state.activePeople.first { $0.id == game.state.lastViewed }
        if let last, !game.isOut(last) { return last }
        return game.state.activePeople.first { !game.isOut($0) }
    }
}

enum Reminders {
    private static let id = "card"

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
