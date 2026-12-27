import SwiftUI

struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var blocked = false
    @State private var export: ExportFile?
    @State private var exportFailed = false

    struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    var body: some View {
        let state = model.state
        let both = state.activePeople.contains { $0.kind == .mom } && state.activePeople.contains { $0.kind == .dad }
        VStack(spacing: 0) {
            Text("Settings").font(.head(34)).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    section("Your people") {
                        ForEach(state.activePeople) { person in
                            PersonRow(person: person) { model.overlay = .person(person.id) }
                        }
                        Button { model.overlay = .person(nil) } label: {
                            Text("Add someone").font(.body(17, heavy: true))
                                .frame(maxWidth: .infinity, minHeight: 46).background(Color.yellow)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("Add someone")
                    }
                    section("How often you get a card") {
                        PaceRow(selected: state.schedule.pace, onColor: .yellow, onText: .ink) { pace in
                            model.change { $0.setSchedule(pace: pace, talkDay: $0.state.schedule.talkDay) }
                        }
                        .padding(6)
                    }
                    section("Reminders") {
                        SwitchRow(title: "Nudge me before a card is due", isOn: Binding(
                            get: { state.reminders && !blocked }, set: setReminders))
                        if blocked {
                            VStack(alignment: .leading, spacing: 0) {
                                BodyText(text: "Notifications are off for this app in iOS Settings.")
                                LinkButton(title: "Open iOS Settings") {
                                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                        Menu {
                            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
                                Button(LocalDay.weekdayNames[day - 1]) { setDay(day) }
                            }
                            Button("It varies") { setDay(nil) }
                        } label: {
                            row("Day we usually talk",
                                state.schedule.talkDay.map { LocalDay.weekdayNames[$0 - 1] } ?? "It varies")
                        }
                        .accessibilityIdentifier("Day we usually talk")
                    }
                    section("Cards and memories") {
                        if both {
                            SwitchRow(title: "Cards about them as a couple", isOn: Binding(
                                get: { state.couple },
                                set: { on in
                                    model.change { $0.setAnswers(age: $0.state.age, living: $0.state.living,
                                                                 obstacle: $0.state.obstacle, couple: on) }
                                }))
                        }
                        Button { model.overlay = .answers } label: { row("Your setup answers", "Edit") }
                            .buttonStyle(.plain).accessibilityIdentifier("Your setup answers")
                        Button(action: save) { row("Save a copy of everything", "Export") }
                            .buttonStyle(.plain).accessibilityIdentifier("Save a copy of everything")
                        if !AppInfo.appStoreID.isEmpty {
                            Button {
                                if let url = URL(string: "https://apps.apple.com/app/id\(AppInfo.appStoreID)?action=write-review") {
                                    openURL(url)
                                }
                            } label: { row("Rate the app", "App Store") }
                            .buttonStyle(.plain)
                        }
                    }
                    if exportFailed { BodyText(text: "The copy couldn’t be made. Free up some space and try again.", heavy: true) }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
        }
        .foregroundStyle(Color.ink)
        .font(.body())
        .background { PageBackground(color: .teal) }
        .task(id: scenePhase) { blocked = await Reminders.isBlocked() }
        .sheet(item: $export) { file in ShareSheet(items: [file.url]) }
    }

    private func setDay(_ day: Int?) {
        model.change { $0.setSchedule(pace: $0.state.schedule.pace, talkDay: day) }
    }

    private func setReminders(_ on: Bool) {
        Task {
            if on {
                let granted = await Reminders.requestPermission()
                blocked = await Reminders.isBlocked()
                model.change { $0.state.reminders = granted }
            } else {
                model.change { $0.state.reminders = false }
            }
        }
    }

    private func save() {
        do {
            let url = try Exporter(state: model.state, dealer: model.game.dealer, media: model.media).write()
            export = ExportFile(url: url)
            exportFailed = false
        } catch {
            exportFailed = true
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.head(20)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }
                .background(.white, in: .rect(cornerRadius: 20))
                .clipShape(.rect(cornerRadius: 20))
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).multilineTextAlignment(.leading)
            Spacer()
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.body(16, heavy: true))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(minHeight: 46)
        .contentShape(.rect)
    }
}

struct PersonRow: View {
    let person: Person
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(person.name.prefix(1).uppercased())
                    .font(.head(20))
                    .frame(width: 42, height: 42)
                    .background(person.world == .fridge ? Color.softPink : .mustard, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(person.name).font(.body(17, heavy: true)).lineLimit(2)
                    Text("The \(person.world.placeName)").font(.body())
                }
                Spacer()
                Text("Edit").font(.body(16, heavy: true))
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(minHeight: 54)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("edit \(person.name)")
    }
}
