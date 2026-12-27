import SwiftUI

/// Picking the day we usually talk, in the same chunky tiles as the reminder screen.
struct TalkDaySheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let world = model.currentPerson?.world ?? .fridge
        BottomSheet(close: { model.sheet = nil }) {
            HStack {
                Heading(text: "Day we usually talk", size: 28, world: world)
                CircleButton(kind: .close, label: "Close", fill: Color(hex: 0xE4F4F1)) { model.sheet = nil }
            }
            DayGrid(selected: model.state.schedule.talkDay, fill: Color(hex: 0xE4F4F1)) { day in
                model.change { $0.setSchedule(pace: $0.state.schedule.pace, talkDay: day) }
                model.sheet = nil
            }
            .environment(\.world, world)
            .padding(.top, 8)
        }
    }
}

/// Says what a reminder is before Apple's own pop-up, which can't be restyled, only introduced.
struct ReminderSheet: View {
    /// The second ask, after their fourth find, shows what a reminder looks like.
    var again = false
    @Environment(AppModel.self) private var model

    var body: some View {
        let world = model.currentPerson?.world ?? .fridge
        BottomSheet(close: { model.sheet = nil }) {
            Art(name: "face-smile", width: 56, height: 56)
                .frame(width: 84, height: 84)
                .background(world.cardBack, in: .rect(cornerRadius: 22))
                .rotationEffect(.degrees(-7))
                .popIn(0.15, tilt: -30)
            Heading(text: "Want a nudge?", size: 30, world: world, centered: true).padding(.top, 8)
            BodyText(text: "One before a card is due. Nothing else.", size: 17, centered: true)
            if again, let person = model.currentPerson, let due = model.state.schedule.nextDue {
                VStack(spacing: 0) {
                    BodyText(text: "Your card’s due \(model.dueDay(due))", heavy: true, centered: true)
                    BodyText(text: "\(person.name)’s mystery card is waiting.", centered: true)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Color(hex: 0xE4F4F1), in: .rect(cornerRadius: 20))
                .padding(.top, 8)
                .accessibilityElement(children: .combine)
            }
            BigButton(title: "Remind me", fill: world.ink) {
                Task {
                    let granted = await Reminders.requestPermission()
                    model.change { $0.state.reminders = granted }
                    model.sheet = nil
                }
            }
            .padding(.top, 12)
            LinkButton(title: again ? "No thanks" : "Not now") { model.sheet = nil }
        }
    }
}
