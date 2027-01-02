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
        let world = model.currentPerson?.world ?? .fridge
        let both = state.activePeople.contains { $0.kind == .mom } && state.activePeople.contains { $0.kind == .dad }
        VStack(spacing: 0) {
            Text("Settings").font(.head(34, world)).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    section(world: world, "Your people") {
                        ForEach(state.activePeople) { person in
                            PersonRow(person: person) { model.overlay = .person(person.id) }
                        }
                        Button { model.addSomeone() } label: {
                            Text("Add someone").font(.body(17, heavy: true))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .foregroundStyle(world.theme.onAccent).background(world.theme.accent)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("Add someone")
                    }
                    section(world: world, "How often to nudge you") {
                        PaceRow(selected: state.schedule.pace, onColor: world.theme.accent, onText: world.theme.onAccent,
                                inside: (outer: 20, gap: 6)) { pace in
                            model.change { $0.setSchedule(pace: pace, talkDay: $0.state.schedule.talkDay) }
                        }
                        .padding(6)
                    }
                    section(world: world, "Reminders") {
                        SwitchRow(title: "Send me a nudge", isOn: Binding(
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
                        Button { model.sheet = .talkDay } label: {
                            row("Day we usually talk",
                                state.schedule.talkDay.map { LocalDay.weekdayNames[$0 - 1] } ?? "It varies")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("Day we usually talk")
                    }
                    if !model.plan.everyoneFree {
                        section(world: world, "Your plan") { PlanRows() }
                    }
                    section(world: world, "Cards and memories") {
                        if both {
                            SwitchRow(title: CoupleTitle.text(
                                mom: state.activePeople.first { $0.kind == .mom }?.name ?? "",
                                dad: state.activePeople.first { $0.kind == .dad }?.name ?? ""), isOn: Binding(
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
                        Button { model.sheet = .privacy } label: { row("Privacy", "Read") }
                            .buttonStyle(.plain).accessibilityIdentifier("Privacy")
                        FeedbackLink { row("Send feedback", "Write") }
                            .accessibilityIdentifier("Send feedback")
                        Button {
                            if let url = URL(string: "https://apps.apple.com/app/id\(AppInfo.appStoreID)?action=write-review") {
                                openURL(url)
                            }
                        } label: { row("Rate the app", "App Store") }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("Rate the app")
                    }
                    if exportFailed {
                        BodyText(text: "The copy couldn’t be made. Free up some space and try again.", heavy: true)
                        TellUsLink(color: world.ink)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
        }
        .foregroundStyle(world.ink)
        .font(.body())
        .background { PageBackground(color: world.background, scenery: world.theme.scenery) }
        .task(id: scenePhase) { blocked = await Reminders.isBlocked() }
        .sheet(item: $export) { file in ShareSheet(items: [file.url]) }
    }

    private func setReminders(_ on: Bool) {
        Task {
            if on {
                if await Reminders.isUndecided() {
                    model.sheet = .reminders
                    return
                }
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
            model.somethingFailed()
        }
    }

    private func section(world: World, _ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.head(20, world)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }
                .foregroundStyle(Color.ink)
                .background(.white, in: .rect(cornerRadius: 20))
                .clipShape(.rect(cornerRadius: 20))
                .containerShape(.rect(cornerRadius: 20))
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
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: 42, height: 42)
                    .background(person.world.theme.avatar, in: .circle)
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
