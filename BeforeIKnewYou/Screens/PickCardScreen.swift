import SwiftUI

/// Six cards face down. Tapping one saves the deal, then plays the flip.
struct PickCardScreen: View {
    let person: Person
    let deck: Deck
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var dealt: Card?
    @State private var tapped = 0
    @State private var lifted = false
    @State private var turned = false
    @State private var ready = false
    @State private var wantDeep = false
    @State private var flight: Task<Void, Never>?

    /// Picking again after a redraw. Everything moves faster, since they may do it several times in a row.
    private var again: Bool { model.state.pendingRedraw?.personID == person.id }

    private var world: World { person.world }
    private var dark: Color { world.strong }

    var body: some View {
        ZStack {
            Page(background: dark, ink: .white) {
                HStack {
                    CircleButton(kind: .close, label: "Close", color: dark) { model.go(.tabs) }
                    Spacer()
                    Tag(text: deck.title(for: person), fill: deck.color(in: world))
                    Spacer()
                    Color.clear.frame(width: 46, height: 46)
                }
                Heading(text: "Pick one. No peeking.", size: 37, world: world, centered: true).padding(.top, 26)
                BodyText(text: "Whatever you flip is your mission.", centered: true).padding(.top, 8)
                Spacer(minLength: 16)
                ViewThatFits(in: .vertical) {
                    SixCards(world: world, quick: again, pick: flip)
                    SixCards(world: world, width: 90, quick: again, pick: flip)
                }
                Spacer(minLength: 8)
            } footer: {
                if model.game.dealer.deepAllowed(person, model.state), !again {
                    Button { wantDeep.toggle() } label: {
                        Text(wantDeep ? "A deep one it is. Pick a card." : "Give me a deep one")
                            .font(.body(16, heavy: true))
                            .foregroundStyle(wantDeep ? dark : .white)
                            .padding(.horizontal, 20).frame(minHeight: 44)
                            .background(wantDeep ? Color.white : .clear, in: .capsule)
                            .overlay { Capsule().strokeBorder(.white, lineWidth: 2) }
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 14)
                    .accessibilityAddTraits(wantDeep ? .isSelected : [])
                    .accessibilityIdentifier("deep")
                }
                BodyText(text: model.plan.entitled ? "Redraw as often as you like." : "You get one redraw a month.",
                         centered: true)
            }
            .accessibilityHidden(dealt != nil)

            if let card = dealt {
                FlipStage(person: person, card: card, dark: dark, tapped: tapped, lifted: lifted, turned: turned,
                          ready: ready, skip: finishFlip) { model.go(.mission) }
            }
        }
        .onDisappear { flight?.cancel() }
    }

    private func flip(_ index: Int) {
        guard dealt == nil else { return }
        let quick = again
        // The card is chosen and saved before anything moves.
        guard let card = model.change({ $0.flip(person: person.id, deck: deck, wantDeep: wantDeep) }) else {
            model.go(.tabs)
            return
        }
        tapped = index
        dealt = card
        let slow = card.level == .deep
        let total = quick ? 0.35 : slow ? 1.1 : 0.7
        flight = Task {
            if reduceMotion {
                withAnimation(.easeInOut(duration: 0.2)) { lifted = true; turned = true }
                try? await Task.sleep(for: .seconds(0.2))
            } else {
                await Task.yield()
                withAnimation(.easeOut(duration: total * 0.3)) { lifted = true }
                try? await Task.sleep(for: .seconds(total * 0.25))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: total * 0.75, bounce: 0.22)) { turned = true }
                try? await Task.sleep(for: .seconds(total * 0.75))
            }
            guard !Task.isCancelled else { return }
            land()
        }
    }

    private func land() {
        Haptics.medium()
        withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.25)) { ready = true }
    }

    /// A tap during the flip finishes it at once.
    private func finishFlip() {
        guard !ready else { return }
        flight?.cancel()
        lifted = true
        turned = true
        land()
    }
}

/// The six cards are dealt out from below, then one winks now and then while they wait.
struct SixCards: View {
    let world: World
    var width: CGFloat = 104
    var quick = false
    let pick: (Int) -> Void
    private let tilts = [-4.0, 3, -2, 4, -3, 2]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// How many have left the deck so far.
    @State private var out = 0
    @State private var winking: Int?

    private var gap: CGFloat { width < 104 ? 18 : 26 }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 18), count: 3), spacing: gap) {
            ForEach(0..<6, id: \.self) { i in
                let waiting = !reduceMotion && i >= out
                Button { pick(i) } label: {
                    CardBack(world: world, width: width, height: width * 152 / 104)
                        .overlay { if winking == i { Wink(world: world).padding(7) } }
                        .rotationEffect(.degrees(tilts[i] + (winking == i ? 5 : 0)))
                        .scaleEffect(winking == i ? 1.06 : 1)
                }
                .buttonStyle(.plain)
                // All six start in one stack under the middle of the grid.
                .rotationEffect(.degrees(waiting ? -tilts[i] * 4 : 0))
                .offset(x: waiting ? Double(1 - i % 3) * (width + 18) : 0,
                        y: waiting ? (i < 3 ? 520 : 340) : 0)
                .opacity(waiting ? 0 : 1)
                .accessibilityLabel("Face-down card, \(i + 1) of 6")
                .accessibilityIdentifier("card \(i + 1)")
            }
        }
        .task(id: reduceMotion) { await play() }
    }

    private func play() async {
        guard !reduceMotion else { return }
        // Let the page arrive first.
        if !quick { try? await Task.sleep(for: .seconds(0.25)) }
        while out < 6, !Task.isCancelled {
            withAnimation(.spring(duration: quick ? 0.25 : 0.45, bounce: 0.25)) { out += 1 }
            Haptics.light()
            try? await Task.sleep(for: .seconds(quick ? 0.025 : 0.09))
        }
        var last = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.6...2.8)))
            guard !Task.isCancelled else { return }
            last = (last + Int.random(in: 1...5)) % 6
            withAnimation(.spring(duration: 0.25, bounce: 0.5)) { winking = last }
            try? await Task.sleep(for: .seconds(0.55))
            withAnimation(.spring(duration: 0.25)) { winking = nil }
        }
    }
}

/// Drawn over a card back: hides the right eye and puts a shut one there.
private struct Wink: View {
    let world: World

    var body: some View {
        Canvas { context, size in
            // The same 102 by 144 card that every back is drawn on.
            let k = min(size.width / 102, size.height / 144)
            context.translateBy(x: (size.width - 102 * k) / 2, y: (size.height - 144 * k) / 2)
            context.scaleBy(x: k, y: k)
            context.fill(Path(ellipseIn: CGRect(x: 55, y: 60, width: 14, height: 14)), with: .color(.white))
            var eye = Path()
            eye.move(to: CGPoint(x: 56.5, y: 68))
            eye.addQuadCurve(to: CGPoint(x: 67.5, y: 68), control: CGPoint(x: 62, y: 61))
            context.stroke(eye, with: .color(world == .garage ? .brown : .ink),
                           style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        }
        .allowsHitTesting(false)
    }
}

/// The tapped card lifts, grows and turns over while the rest fade back.
struct FlipStage: View {
    let person: Person
    let card: Card
    let dark: Color
    let tapped: Int
    let lifted: Bool
    let turned: Bool
    let ready: Bool
    let skip: () -> Void
    let go: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let width = min(300, proxy.size.width - 60)
            let height = min(420, proxy.size.height - 130)
            // Where the tapped card sat in the grid, relative to the middle.
            let from = CGSize(width: Double(tapped % 3 - 1) * 122, height: tapped < 3 ? -60 : 118)
            ZStack {
                dark.ignoresSafeArea().opacity(lifted ? 1 : 0)
                VStack(spacing: 30) {
                    ZStack {
                        CardBack(world: person.world, width: width, height: height, border: 12, radius: 30)
                            .opacity(turned ? 0 : 1)
                            .rotation3DEffect(.degrees(reduceMotion ? 0 : (turned ? 180 : 0)), axis: (0, 1, 0), perspective: 0.5)
                        CardFront(person: person, card: card)
                            .frame(width: width, height: height)
                            .opacity(turned ? 1 : 0)
                            .rotation3DEffect(.degrees(reduceMotion ? 0 : (turned ? 0 : -180)), axis: (0, 1, 0), perspective: 0.5)
                    }
                    .scaleEffect(reduceMotion || lifted ? 1 : 104 / width)
                    .offset(reduceMotion || lifted ? .zero : from)

                    BigButton(title: "I’m in", fill: person.world.theme.flip, text: person.world.theme.onFlip, height: 60, action: go)
                        .frame(width: width)
                        .opacity(ready ? 1 : 0)
                        .offset(y: ready || reduceMotion ? 0 : 14)
                        .disabled(!ready)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .contentShape(.rect)
            .onTapGesture(perform: skip)
        }
        .accessibilityAddTraits(.isModal)
    }
}

struct CardFront: View {
    let person: Person
    let card: Card

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits {
                HStack { deckTag; Spacer(); levelTag }
                VStack { deckTag; levelTag }
            }
            Art(name: card.icon, width: 150, height: 118).frame(maxHeight: .infinity)
            Heading(text: CardText.fill(card.mission, name: person.name, pronoun: person.pronoun),
                    size: 29, world: person.world, centered: true, isHeader: false)
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 30)
        .background(.white, in: .rect(cornerRadius: 30))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .combine)
    }

    private var deckTag: some View { Tag(text: card.deck.title(for: person), fill: card.deck.color(in: .fridge)) }
    private var levelTag: some View { Tag(text: card.level.title, fill: .paleTeal) }
}
