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

    private var world: World { person.world }
    private var dark: Color { world.strong }

    var body: some View {
        ZStack {
            Page(background: dark, ink: .white) {
                HStack {
                    CircleButton(kind: .close, label: "Close", color: dark) { model.go(.tabs) }
                    Spacer()
                    Tag(text: deck.title, fill: deck.color(in: world))
                    Spacer()
                    Color.clear.frame(width: 46, height: 46)
                }
                Heading(text: "Pick one. No peeking.", size: 37, world: world, centered: true).padding(.top, 26)
                BodyText(text: "Whatever you flip is your mission.", centered: true).padding(.top, 8)
                Spacer(minLength: 16)
                ViewThatFits(in: .vertical) {
                    SixCards(world: world, pick: flip)
                    SixCards(world: world, width: 90, pick: flip)
                }
                Spacer(minLength: 8)
            } footer: {
                if model.game.dealer.deepAllowed(person, model.state), model.state.pendingRedraw?.personID != person.id {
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
                BodyText(text: "You get one redraw a month.", centered: true)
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
        // The card is chosen and saved before anything moves.
        guard let card = model.change({ $0.flip(person: person.id, deck: deck, wantDeep: wantDeep) }) else {
            model.go(.tabs)
            return
        }
        tapped = index
        dealt = card
        let slow = card.level == .deep
        let total = slow ? 1.1 : 0.7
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

struct SixCards: View {
    let world: World
    var width: CGFloat = 104
    let pick: (Int) -> Void
    private let tilts = [-4.0, 3, -2, 4, -3, 2]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 18), count: 3), spacing: width < 104 ? 18 : 26) {
            ForEach(0..<6, id: \.self) { i in
                Button { pick(i) } label: {
                    CardBack(world: world, width: width, height: width * 152 / 104).rotationEffect(.degrees(tilts[i]))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Face-down card, \(i + 1) of 6")
                .accessibilityIdentifier("card \(i + 1)")
            }
        }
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

    private var deckTag: some View { Tag(text: card.deck.title, fill: card.deck.color(in: .fridge)) }
    private var levelTag: some View { Tag(text: card.level.title, fill: .paleTeal) }
}
