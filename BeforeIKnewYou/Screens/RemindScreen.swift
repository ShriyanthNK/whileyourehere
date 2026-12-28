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
    private var openName: String { model.currentPerson?.name ?? "Mom" }
    /// Nothing left to ask without a plan: what's coming is the two follow-ups.
    private var followingUp: Bool { free && model.openCard == nil }
    private var world: World { model.currentPerson?.world ?? .fridge }

    private var heading: String {
        if !free { return "Keep hearing \(openName)’s stories" }
        return followingUp ? "\(openName) has more stories" : "Don’t let this one slip"
    }

    private var line: String {
        if !free { return "We’ll remind you to ask. And if you stop flipping, we’ll nudge you." }
        return followingUp ? "Two reminders, then we leave you alone." : "We’ll remind you to ask \(openName)."
    }

    var body: some View {
        let schedule = model.state.schedule
        Page(background: world.background, ink: world.ink) {
            // Small phones need the room for the day buttons.
            if !short {
                Art(name: world.theme.cardArt == nil ? world.theme.art : world.rawValue, width: 150, height: 96)
                    .swingIn(DropTimeline.card(0, dropTime))
            }
            Heading(text: heading, size: short ? 28 : 34, world: world, centered: true)
                .padding(.top, short ? 4 : 12)
                .accessibilityFocused($headingFocused)
            BodyText(text: line, centered: true).padding(.top, 6)
            // What they'll actually get, before anything is asked of them.
            if followingUp { when("In 3 days") }
            ReminderBox()
                .opacity(dropTime < DropTimeline.end ? 0 : 1)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { report(.box, $0) }
                .padding(.top, followingUp ? 0 : short ? 8 : 18)
                .id(DropPart.box)
            if followingUp {
                when("In 2 weeks")
                NudgeExample(title: "Someday you’ll wish you’d asked",
                             text: "\(openName) still has stories for you. Hear one while you can.", world: world)
                    .popped(DropTimeline.button(0, dropTime))
            }
            if !free {
                label("Nudge me")
                PaceRow(selected: schedule.pace) { pace in
                    model.change { $0.setSchedule(pace: pace, talkDay: $0.state.schedule.talkDay) }
                }
            }
            if !followingUp {
                label("When do you usually talk?")
                DayGrid(selected: schedule.talkDay) { talkDay in
                    model.change { $0.setSchedule(pace: $0.state.schedule.pace, talkDay: talkDay) }
                }
            }
            Spacer(minLength: short ? 0 : 12)
        } footer: {
            BigButton(title: asked ? "Set it" : free ? "Remind me" : "Set it and remind me",
                      fill: world.theme.primary, text: world.theme.onPrimary, height: short ? 54 : 64) {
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
                LinkButton(title: free ? "No thanks" : "Set it, no reminders", color: world.ink) {
                    model.change { $0.state.remindersDeclined = true }
                    model.finishRemind()
                }.padding(.top, 4)
                    .popped(DropTimeline.button(1, dropTime))
            }
            BodyText(text: "Change it anytime in Settings.", centered: true)
                .popped(DropTimeline.button(2, dropTime))
        }
        .environment(\.world, world)
        .onAppear { if UIAccessibility.isVoiceOverRunning { headingFocused = true } }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.head(20, world)).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, short ? 6 : 18).padding(.bottom, short ? 4 : 9)
            .accessibilityAddTraits(.isHeader)
    }

    private func when(_ text: String) -> some View {
        BodyText(text: text, size: 15, heavy: true).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, short ? 8 : 18).padding(.bottom, 5)
    }
}

/// A second example nudge, drawn like the one that drops in.
private struct NudgeExample: View {
    let title: String
    let text: String
    let world: World

    var body: some View {
        HStack(spacing: 12) {
            SmileyFace(world: world, size: 30)
                .frame(width: 44, height: 44)
                .nestedBackground(world.cardBack, outer: 22, gap: 12)
            VStack(alignment: .leading, spacing: 0) {
                BodyText(text: title, heavy: true)
                BodyText(text: text)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .foregroundStyle(Color.ink)
        .background(.white, in: .rect(cornerRadius: 22))
        .containerShape(.rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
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
