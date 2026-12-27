import SwiftUI

extension Pace {
    /// Two short lines, so the label has room around it.
    var stacked: String {
        switch self {
        case .twiceWeekly: "Twice\na week"
        case .weekly: "Weekly"
        case .biweekly: "Every\n2 weeks"
        }
    }
}

/// Pace and talk day, asked only after the first find.
struct RemindScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let schedule = model.state.schedule
        let find = model.state.finds.last
        let person = find.flatMap { model.state.person($0.personID) } ?? model.currentPerson
        let example = find.flatMap { model.game.dealer.card($0.cardID) }.map {
            $0.level == .deep ? "Your card is waiting."
                : CardText.fill($0.reminder, name: person?.name ?? "", pronoun: person?.pronoun ?? .they)
        } ?? ""
        let day = schedule.nextDue.map { model.dueDay($0) } ?? "soon"

        Page(background: .paleBlue) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Color.pink).frame(width: 116, height: 158)
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 7) }
                    .rotationEffect(.degrees(-13)).offset(x: -63)
                RoundedRectangle(cornerRadius: 16).fill(Color.blue).frame(width: 116, height: 158)
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 7) }
                CardBack(world: .fridge).rotationEffect(.degrees(12)).offset(x: 63)
            }
            .scaleEffect(0.72)
            .frame(height: 118)
            .accessibilityHidden(true)
            Heading(text: "One down. When’s the next one?", size: 34, centered: true).padding(.top, 10)
            label("How often")
            PaceRow(selected: schedule.pace) { pace in
                model.change { $0.setSchedule(pace: pace, talkDay: $0.state.schedule.talkDay) }
            }
            label("A day you usually talk")
            DayGrid(selected: schedule.talkDay) { talkDay in
                model.change { $0.setSchedule(pace: $0.state.schedule.pace, talkDay: talkDay) }
            }
            HStack(spacing: 12) {
                SmileyFace(world: person?.world ?? .fridge, size: 30)
                    .frame(width: 44, height: 44)
                    .nestedBackground((person?.world ?? .fridge).cardBack, outer: 22, gap: 12)
                VStack(alignment: .leading, spacing: 0) {
                    BodyText(text: "Your card’s due \(day)", heavy: true)
                    BodyText(text: example)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(.white, in: .rect(cornerRadius: 22))
            .containerShape(.rect(cornerRadius: 22))
            .padding(.top, 20)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("What a reminder looks like. Your card’s due \(day). \(example)")
            Spacer(minLength: 12)
        } footer: {
            BigButton(title: "Set it and remind me") {
                Task {
                    // Apple's pop-up only shows after this tap.
                    let granted = await Reminders.requestPermission()
                    model.change { $0.state.reminders = granted }
                    model.finishFlow()
                }
            }
            LinkButton(title: "Set it, no reminders") {
                model.change { $0.state.remindersDeclined = true }
                model.finishFlow()
            }.padding(.top, 4)
            BodyText(text: "Change it anytime in Settings.", centered: true)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.head(20)).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 18).padding(.bottom, 9)
            .accessibilityAddTraits(.isHeader)
    }
}

struct PaceRow: View {
    let selected: Pace
    var onColor: Color = .ink
    var onText: Color = .white
    /// The card this row sits in, when it sits in one.
    var inside: (outer: CGFloat, gap: CGFloat)?
    let pick: (Pace) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 9))
        layout {
            ForEach(Pace.allCases, id: \.self) { pace in
                Button { pick(pace) } label: {
                    Text(typeSize.isAccessibilitySize ? pace.title : pace.stacked)
                        .font(.body(16, heavy: true)).multilineTextAlignment(.center)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(pace == selected ? onText : Color.ink)
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: 66)
                        .nestedBackground(pace == selected ? onColor : .white, outer: inside?.outer ?? 19, gap: inside?.gap ?? 0)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(pace == selected ? .isSelected : [])
                .accessibilityLabel(pace.title)
                .accessibilityIdentifier(pace.title)
            }
        }
    }
}

struct DayGrid: View {
    let selected: Int?
    var fill: Color = .white
    let pick: (Int?) -> Void
    @Environment(\.world) private var world
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Monday first, then "it varies".
    private let days: [Int?] = [2, 3, 4, 5, 6, 7, 1, nil]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: typeSize.isAccessibilitySize ? 2 : 4), spacing: 9) {
            ForEach(days, id: \.self) { day in
                let title = day.map { String(LocalDay.weekdayNames[$0 - 1].prefix(3)) } ?? "It varies"
                Button { pick(day) } label: {
                    Text(title).font(.body(16, heavy: true)).lineLimit(1).minimumScaleFactor(0.6)
                        .foregroundStyle(day == selected ? .white : Color.ink)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(day == selected ? world.ink : fill, in: .rect(cornerRadius: 19))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(day.map { LocalDay.weekdayNames[$0 - 1] } ?? "It varies")
                .accessibilityAddTraits(day == selected ? .isSelected : [])
                .accessibilityIdentifier(title)
            }
        }
    }
}
