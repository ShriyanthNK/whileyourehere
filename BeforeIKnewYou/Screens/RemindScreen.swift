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

private extension View {
    /// Swings down from its top edge into place.
    func swingIn(_ p: Double) -> some View {
        rotationEffect(.degrees(-42 * (1 - p)), anchor: .top).opacity(min(1, p * 3))
    }

    func popped(_ p: Double) -> some View { scaleEffect(0.7 + 0.3 * p).opacity(min(1, p * 2)) }
}

/// Pace and talk day, asked only after the first find.
struct RemindScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dropTime) private var dropTime
    @Environment(\.dropReport) private var report
    @AccessibilityFocusState private var headingFocused: Bool
    @Environment(\.hasBottomInset) private var hasBottomInset
    /// Home-button phones are short, so everything closes up to keep the whole page in view.
    private var short: Bool { !hasBottomInset }
    private var asked: Bool { model.state.trialAsked == true }
    /// Without a plan there's one card, so there's no pace to pick.
    private var free: Bool { !model.plan.entitled }
    private var heading: String {
        guard free else { return "Want to keep going? Pick how often." }
        guard model.openCard != nil, let name = model.currentPerson?.name else { return "Want a nudge now and then?" }
        return "Want a nudge to ask \(name)?"
    }

    var body: some View {
        let schedule = model.state.schedule
        Page(background: .paleBlue) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Color.pink).frame(width: 116, height: 158)
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 7) }
                    .rotationEffect(.degrees(-13)).offset(x: -63)
                    .swingIn(DropTimeline.card(0, dropTime))
                RoundedRectangle(cornerRadius: 16).fill(Color.blue).frame(width: 116, height: 158)
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 7) }
                    .swingIn(DropTimeline.card(1, dropTime))
                CardBack(world: model.currentPerson?.world ?? .fridge).rotationEffect(.degrees(12)).offset(x: 63)
                    .swingIn(DropTimeline.card(2, dropTime))
            }
            .scaleEffect(short ? 0.4 : 0.72)
            .frame(height: short ? 62 : 118)
            .padding(.top, short ? -8 : 0)
            .accessibilityHidden(true)
            Heading(text: heading, size: short ? 28 : 34, centered: true).padding(.top, short ? 0 : 10)
                .accessibilityFocused($headingFocused)
            if !free {
                label("How often")
                PaceRow(selected: schedule.pace) { pace in
                    model.change { $0.setSchedule(pace: pace, talkDay: $0.state.schedule.talkDay) }
                }
            }
            // The day only matters while there's a card left to ask.
            if !free || model.openCard != nil {
                label("A day you usually talk")
                DayGrid(selected: schedule.talkDay) { talkDay in
                    model.change { $0.setSchedule(pace: $0.state.schedule.pace, talkDay: talkDay) }
                }
            }
            ReminderBox()
                .opacity(dropTime < DropTimeline.end ? 0 : 1)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { report(.box, $0) }
                .padding(.top, short ? 8 : 20)
                .id(DropPart.box)
            Spacer(minLength: short ? 0 : 12)
        } footer: {
            BigButton(title: asked ? "Set it" : free ? "Remind me" : "Set it and remind me", height: short ? 54 : 64) {
                guard !asked else {
                    model.finishRemind()
                    return
                }
                Task {
                    // Apple's pop-up only shows after this tap.
                    let granted = await Reminders.requestPermission()
                    model.change { $0.state.reminders = granted }
                    model.finishRemind()
                }
            }
            .popped(DropTimeline.button(0, dropTime))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { report(.footer, $0) }
            if !asked {
                LinkButton(title: free ? "No thanks" : "Set it, no reminders") {
                    model.change { $0.state.remindersDeclined = true }
                    model.finishRemind()
                }.padding(.top, 4)
                    .popped(DropTimeline.button(1, dropTime))
            }
            BodyText(text: "Change it anytime in Settings.", centered: true)
                .popped(DropTimeline.button(2, dropTime))
        }
        .onAppear { if UIAccessibility.isVoiceOverRunning { headingFocused = true } }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.head(20)).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, short ? 6 : 18).padding(.bottom, short ? 4 : 9)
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var pill

    private var corner: CGFloat { inside.map { max($0.outer - $0.gap, 0) } ?? 19 }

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
                }
                .buttonStyle(PressStyle())
                .accessibilityAddTraits(pace == selected ? .isSelected : [])
                .accessibilityLabel(pace.title)
                .accessibilityIdentifier(pace.title)
            }
        }
        .background {
            ZStack {
                layout {
                    ForEach(Pace.allCases, id: \.self) { pace in
                        RoundedRectangle(cornerRadius: corner).fill(.white)
                            .matchedGeometryEffect(id: pace, in: pill)
                    }
                }
                RoundedRectangle(cornerRadius: corner).fill(onColor)
                    .matchedGeometryEffect(id: selected, in: pill, isSource: false)
            }
        }
        .animation(reduceMotion ? nil : .glide, value: selected)
        .sensoryFeedback(.selection, trigger: selected)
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
                        .background(day == selected ? world.strong : fill, in: .rect(cornerRadius: 19))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(day.map { LocalDay.weekdayNames[$0 - 1] } ?? "It varies")
                .accessibilityAddTraits(day == selected ? .isSelected : [])
                .accessibilityIdentifier(title)
            }
        }
    }
}
