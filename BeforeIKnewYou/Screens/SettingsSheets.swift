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
    /// The second ask (third find, or a free user passing on the plans) shows a real reminder.
    var again = false
    @Environment(AppModel.self) private var model

    var body: some View {
        let world = model.currentPerson?.world ?? .fridge
        BottomSheet(close: { model.sheet = nil }) {
            SmileyFace(world: world, size: 56)
                .frame(width: 84, height: 84)
                .background(world.cardBack, in: .rect(cornerRadius: 22))
                .rotationEffect(.degrees(-7))
                .popIn(0.15, tilt: -30)
            Heading(text: "Want a nudge?", size: 30, world: world, centered: true).padding(.top, 8)
            BodyText(text: model.plan.entitled || !again ? "On the schedule you pick. They stop if you’re away."
                        : "Two reminders, then we leave you alone.", size: 17, centered: true)
            if again, let next = model.nudgePreview.first {
                VStack(spacing: 0) {
                    BodyText(text: next.title, heavy: true, centered: true)
                    BodyText(text: next.body, centered: true)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Color(hex: 0xE4F4F1), in: .rect(cornerRadius: 20))
                .padding(.top, 8)
                .accessibilityElement(children: .combine)
            }
            BigButton(title: "Remind me", fill: world.strong) {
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

/// The privacy policy in plain words. It's in the app, so it reads with no connection.
/// Keep it saying the same as AppStore/privacy-policy.md.
struct PrivacySheet: View {
    @Environment(AppModel.self) private var model

    private let parts: [(String, String)] = [
        ("Nothing is collected", "There’s no account, no server of ours, no tracking and no ads. It only goes online to talk to Apple about subscriptions."),
        ("It stays on your iPhone", "Names, places, your setup answers, notes, photos and voice clips are kept on your phone. We can’t see any of it. An iPhone backup may include it."),
        ("Buying", "Apple handles payment. We never see your card or your name."),
        ("Camera and microphone", "Used only when you add a photo or record a clip. Ask first before you record someone."),
        ("Only you send things", "A text, a shared picture, a saved copy or an email leaves your phone only when you send it."),
        ("Erasing it", "Delete the app and what it kept on your phone is gone. Removing a person keeps their finds."),
    ]

    var body: some View {
        BottomSheet(close: { model.sheet = nil }) {
            HStack {
                Heading(text: "Your privacy", size: 28)
                CircleButton(kind: .close, label: "Close", fill: Color(hex: 0xE4F4F1)) { model.sheet = nil }
            }
            ForEach(parts, id: \.0) { part in
                VStack(alignment: .leading, spacing: 2) {
                    Text(part.0).font(.body(17, heavy: true)).accessibilityAddTraits(.isHeader)
                    Text(part.1).font(.body())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
            }
        }
    }
}
