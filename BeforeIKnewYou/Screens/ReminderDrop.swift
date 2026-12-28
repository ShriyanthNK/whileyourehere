import SwiftUI

enum DropPart { case box, footer }

extension EnvironmentValues {
    /// Seconds into the drop. Infinite means everything is simply in place.
    @Entry var dropTime = Double.infinity
    @Entry var dropReport: (DropPart, CGRect) -> Void = { _, _ in }
}

/// The example reminder. The same view falls, buzzes and then sits on the page.
struct ReminderBox: View {
    var faceScale = 1.0
    @Environment(AppModel.self) private var model

    /// The nudge they'd really get: about the open card, the next one, or a follow-up.
    private func lines(open: OpenCard?, person: Person?) -> (String, String) {
        let name = person?.name ?? "Mom"
        if let open, let card = model.game.dealer.card(open.cardID) {
            return ("Ask \(name) today?", card.level == .deep ? "Open it when you have a quiet minute."
                : CardText.fill(card.reminder, name: name, pronoun: person?.pronoun ?? .they))
        }
        if model.plan.entitled { return ("A card about \(name) is face down", "Flip it and see what you get to ask.") }
        return ("You can’t ask \(name) forever", "There’s so much you haven’t heard yet.")
    }

    var body: some View {
        // An open card is what the nudge would be about; otherwise the one they just answered.
        let open = model.openCard
        let find = model.state.finds.last
        let person = open.flatMap { model.state.person($0.personID) }
            ?? find.flatMap { model.state.person($0.personID) } ?? model.currentPerson
        // The real first nudge when there is one.
        let next = model.nudgePreview.first
        let (fallbackTitle, fallbackBody) = lines(open: open, person: person)
        let title = next?.title ?? fallbackTitle
        let example = next?.body ?? fallbackBody
        let world = person?.world ?? .fridge

        HStack(spacing: 12) {
            SmileyFace(world: world, size: 30)
                .frame(width: 44, height: 44)
                .nestedBackground(world.cardBack, outer: 22, gap: 12)
                .scaleEffect(faceScale)
            VStack(alignment: .leading, spacing: 0) {
                if let next { BodyText(text: model.when(next), size: 13).opacity(0.65) }
                BodyText(text: title, heavy: true)
                BodyText(text: example)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .foregroundStyle(Color.ink)
        .background(.white, in: .rect(cornerRadius: 22))
        .containerShape(.rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("What a reminder looks like. \(title). \(example)")
    }
}

/// The blue page's shape: flat where the box holds it, curling up toward the sides.
private struct Shade: Shape {
    var edge: CGFloat
    var curl: CGFloat
    var held: ClosedRange<CGFloat>

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        path.addLine(to: CGPoint(x: rect.maxX, y: edge - curl))
        path.addQuadCurve(to: CGPoint(x: held.upperBound, y: edge), control: CGPoint(x: held.upperBound, y: edge - curl * 0.2))
        path.addLine(to: CGPoint(x: held.lowerBound, y: edge))
        path.addQuadCurve(to: CGPoint(x: 0, y: edge - curl), control: CGPoint(x: held.lowerBound, y: edge - curl * 0.2))
        path.closeSubpath()
        return path
    }
}

/// Screen 14, with the drop played over the page it came from, the one time there is such a page.
struct ReminderDrop: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = CGRect.zero
    @State private var footerTop = CGFloat.infinity
    @State private var start: Date?
    @State private var faded = false

    var body: some View {
        let from = model.dropFrom
        GeometryReader { proxy in
            let safeTop = proxy.safeAreaInsets.top
            let screen = CGSize(width: proxy.size.width,
                                height: proxy.size.height + safeTop + proxy.safeAreaInsets.bottom)
            ScrollViewReader { scroll in
                TimelineView(.animation(paused: start == nil)) { context in
                    let playing = from != nil && !reduceMotion
                    let t = !playing ? .infinity : start.map { context.date.timeIntervalSince($0) } ?? 0
                    let layout = DropTimeline.Layout(restTop: safeTop + 6, targetTop: box.minY,
                                                     height: box.height, screenHeight: screen.height)
                    let done = t >= DropTimeline.end

                    ZStack(alignment: .topLeading) {
                        if let from, playing, !done {
                            Image(uiImage: from).resizable().ignoresSafeArea().accessibilityHidden(true)
                        }
                        RemindScreen()
                            .environment(\.dropTime, done ? .infinity : t)
                            .environment(\.dropReport) { part, frame in
                                if part == .box { box = frame } else { footerTop = frame.minY }
                            }
                            .mask {
                                Shade(edge: done ? screen.height : DropTimeline.edge(t, layout),
                                      curl: done ? 0 : DropTimeline.curl(t),
                                      held: (box.minX + 14)...max(box.maxX - 14, box.minX + 14))
                                    .ignoresSafeArea()
                            }
                        if playing, !done, box != .zero {
                            ReminderBox(faceScale: DropTimeline.faceScale(t))
                                .font(.body())
                                .frame(width: box.width, height: box.height)
                                .shadow(color: .black.opacity(0.28 * DropTimeline.shadow(t)), radius: 14, y: 8)
                                .rotationEffect(.degrees(DropTimeline.angle(t)))
                                .offset(x: box.minX, y: DropTimeline.boxTop(t, layout))
                                .ignoresSafeArea()
                                .accessibilityHidden(true)
                            // Any touch jumps to the end, and goes no further than this.
                            Color.clear.contentShape(.rect).ignoresSafeArea()
                                .gesture(DragGesture(minimumDistance: 0).onEnded { _ in finish() })
                                .accessibilityHidden(true)
                        }
                        if let from, reduceMotion {
                            Image(uiImage: from).resizable().ignoresSafeArea()
                                .opacity(faded ? 0 : 1)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .task(id: from != nil) { await play(scroll) }
            }
        }
        .onDisappear { model.dropFrom = nil }
    }

    private func play(_ scroll: ScrollViewProxy) async {
        guard model.dropFrom != nil else { return }
        // One beat for the page underneath to lay itself out.
        try? await Task.sleep(for: .seconds(0.05))
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.2)) { faded = true }
            try? await Task.sleep(for: .seconds(0.2))
            return finish()
        }
        // With big text the box can sit below the fold. Bring it up before it lands there.
        if box.maxY > footerTop - 8 {
            scroll.scrollTo(DropPart.box, anchor: .bottom)
            try? await Task.sleep(for: .seconds(0.05))
        }
        // A tap may already have ended it.
        guard !Task.isCancelled, model.dropFrom != nil else { return }
        start = .now
        var passed = 0.0
        for tap in DropTimeline.taps {
            try? await Task.sleep(for: .seconds(tap - passed))
            guard model.dropFrom != nil else { return }
            Haptics.medium()
            passed = tap
        }
        try? await Task.sleep(for: .seconds(DropTimeline.end - passed + 0.05))
        finish()
    }

    private func finish() {
        model.dropFrom = nil
        start = nil
    }
}
