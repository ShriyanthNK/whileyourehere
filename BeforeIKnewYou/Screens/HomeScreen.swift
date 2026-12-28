import SwiftUI

struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let person = model.currentPerson {
            PersonSlide(person: person) { HomePage(person: $0) }
                .contentShape(.rect)
                .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { drag in
                    guard abs(drag.translation.width) > abs(drag.translation.height) * 1.5 else { return }
                    model.swipe(drag.translation.width < 0 ? 1 : -1)
                })
        } else {
            NobodyHome()
        }
    }
}

/// Everyone has been removed.
struct NobodyHome: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(background: .teal) {
            Spacer()
            SmileyFace(size: 90)
            Heading(text: "Nobody here yet", centered: true).padding(.top, 16)
            BodyText(text: "Everything you saved is still in Collection.", centered: true).padding(.top, 8)
            Spacer()
        } footer: {
            BigButton(title: "Add someone") { model.addSomeone() }
        }
    }
}

struct HomePage: View {
    @Environment(\.shortScreen) private var short
    let person: Person
    @Environment(AppModel.self) private var model
    /// Where the finds sit, so the land or counter behind them can line up.
    @State private var findsFrame: CGRect?

    var body: some View {
        let world = person.world
        let out = model.game.isOut(person)
        let people = model.state.activePeople
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    HomeHeader(person: person).padding(.horizontal, 20).padding(.top, short ? 0 : compact(proxy) ? 8 : 12)
                    HomePanel(person: person, compact: compact(proxy)).padding(.horizontal, 20).padding(.top, short ? 6 : compact(proxy) ? 10 : 18)
                    if people.count > 1, !model.state.seenSwipeTip {
                        TipLine(text: "Swipe sideways to switch between them.") {
                            model.change { $0.state.seenSwipeTip = true }
                        }
                        .padding(.horizontal, 20).padding(.top, 10)
                    }
                    if let notice = model.trialNotice {
                        TipLine(text: notice) { model.closeTrialNotice() }
                            .padding(.horizontal, 20).padding(.top, 10)
                    }
                    if model.showsNudgeLine { NudgeLine().padding(.horizontal, 20).padding(.top, 10) }
                    if model.state.paceOfferShowing && model.plan.entitled { PaceOffer().padding(.horizontal, 20).padding(.top, 14) }
                    HStack(alignment: .top, spacing: 0) {
                        // Whoever is on each side peeks in from that side, and only then can you swipe to them.
                        let index = people.firstIndex { $0.id == person.id } ?? 0
                        let before = index > 0 ? people[index - 1] : nil
                        let after = index + 1 < people.count ? people[index + 1] : nil
                        if let before { SideStrip(person: before, leading: true) }
                        HomeWorld(person: person, compact: compact(proxy))
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { findsFrame = $0 }
                            .padding(.leading, before == nil ? 12 : 14)
                            .padding(.trailing, 12)
                        if let after { SideStrip(person: after, leading: false) }
                    }
                    .padding(.top, short ? 6 : compact(proxy) ? 10 : 16)
                    .frame(maxHeight: .infinity)
                    // The first day has one thing to do: flip that card.
                    if !out, !model.state.finds.isEmpty {
                        DeckShelf(person: person).padding(.top, short ? 4 : compact(proxy) ? 8 : 16)
                    } else {
                        Color.clear.frame(height: 16)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { HomePanel(person: person, asButton: true) }
        .foregroundStyle(world.ink)
        .font(.body())
        .background { PageBackground(color: world.background, scenery: world.theme.scenery, ground: findsFrame) }
    }
}

extension HomePage {
    /// With the decks on screen, even the biggest phones need the tighter layout to show them whole.
    /// The fridge or wall still stretches to fill whatever is left.
    private func compact(_ proxy: GeometryProxy) -> Bool {
        proxy.size.height < (model.state.finds.isEmpty ? 700 : 820)
    }
}

struct HomeHeader: View {
    let person: Person
    @Environment(AppModel.self) private var model

    private var status: String {
        let streak = model.state.streak
        if streak.count > 0 { return streak.paused ? "Paused at \(streak.count)" : "\(streak.count) in a row" }
        let total = model.game.dealer.seasonLength(person, model.state)
        return "\(person.finishedThisSeason) of \(total) done"
    }

    var body: some View {
        HStack(spacing: 10) {
            PersonPill(name: person.name, world: person.world) { model.sheet = .switcher }
            // Offered once something is up there to move.
            if model.state.finds.contains(where: { $0.personID == person.id }) {
                Button { model.overlay = .place(person.id) } label: {
                    Art(name: "change-place", width: 26, height: 26)
                        .frame(width: 44, height: 44).background(.white, in: .circle).contentShape(.circle)
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Change place")
                .accessibilityIdentifier("Change place")
            }
            Spacer(minLength: 0)
            Pill(text: status).accessibilityIdentifier("status")
                // A long name gives way first, never the streak.
                .layoutPriority(1)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }
}

/// The card panel: what there is to do right now.
struct HomePanel: View {
    let person: Person
    /// Draws only the main button, for pinning above the tab bar.
    var asButton = false
    var compact = false
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.shortScreen) private var short

    private enum Mode {
        case out, open(Card, missed: Bool), redraw, locked(Person), first, mystery
    }

    private var mode: Mode {
        let state = model.state
        if let open = state.openCard(for: person.id), let card = model.game.dealer.card(open.cardID) {
            return .open(card, missed: open.missed == true)
        }
        if model.game.isOut(person) { return .out }
        if !model.game.isUnlocked(person), let first = state.activePeople.first(where: { !model.game.isOut($0) }) {
            return .locked(first)
        }
        if state.pendingRedraw?.personID == person.id { return .redraw }
        if person.deals.isEmpty { return .first }
        return .mystery
    }

    var body: some View {
        if !asButton {
            panel
        } else if let action {
            BigButton(title: action.title, fill: person.world.button, text: person.world.onButton,
                      height: 60, ring: person.world.theme.buttonRing, action: action.run)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                .background { footerFill }
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    /// The strip behind the pinned button carries on whatever is behind the page there.
    @ViewBuilder private var footerFill: some View {
        switch person.world.theme.scenery {
        case .garden: Color(hex: 0x8FD86F)
        case .backyard: Color(hex: 0x6CC46A)
        case .campsite: Color(hex: 0x174A3F)
        case .diner: Color(hex: 0xD8321F)
        case .stripes: PageBackground(color: person.world.background, scenery: .stripes)
        case .plain, .pegboard: person.world.background
        }
    }

    private var panel: some View {
        let world = person.world
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 22))
        return layout {
            // Smaller on shorter screens, so the decks stay in view above the big button.
            picture.scaleEffect(short ? 0.58 : compact ? 0.74 : 1)
                .frame(width: short ? 68 : compact ? 88 : nil, height: short ? 92 : compact ? 116 : nil)
            VStack(alignment: .leading, spacing: 8) { words }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(world.theme.panelText)
        .padding(.leading, 24).padding(.trailing, 18).padding(.vertical, short ? 6 : compact ? 10 : 18)
        .frame(maxWidth: .infinity, minHeight: short ? 104 : compact ? 136 : 182)
        .background(world.theme.panel, in: .rect(cornerRadius: 26))
        // The card still works if tapped; the button below is the labelled way in.
        .contentShape(.rect(cornerRadius: 26))
        .onTapGesture { action?.run() }
    }

    @ViewBuilder private var picture: some View {
        switch mode {
        case .open(let card, _):
            VStack(spacing: 8) {
                Art(name: card.icon, width: 56, height: 44)
                Heading(text: CardText.fill(card.shortTitle, name: person.name, pronoun: person.pronoun),
                        size: 15, world: person.world, centered: true, isHeader: false)
            }
            .dynamicTypeSize(...DynamicTypeSize.large)
            .foregroundStyle(Color.ink)
            .padding(10)
            .frame(width: 116, height: 158)
            .background(.white, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(person.world.cardBack, lineWidth: 7) }
            .rotationEffect(.degrees(-5))
            .accessibilityHidden(true)
        case .out:
            SmileyFace(world: person.world, size: 100)
                .background(person.world.cardBack, in: .circle.inset(by: -6))
        default:
            if person.world == .garage {
                SecretCard().rotationEffect(.degrees(-5))
            } else {
                BlinkingCard(world: person.world).rotationEffect(.degrees(-5))
            }
        }
    }

    private func title(_ text: String) -> some View {
        Heading(text: text, size: 25, world: person.world)
    }

    /// What the big button by the thumb does right now, if there's anything to do.
    private var action: (title: String, run: () -> Void)? {
        switch mode {
        case .open: ("See it", { model.showCard() })
        case .redraw, .first, .mystery: ("Flip it", { model.startPick(person) })
        case .out, .locked: nil
        }
    }

    @ViewBuilder private var words: some View {
        switch mode {
        case .out:
            title("You’ve asked \(person.name) everything we’ve got")
        case .open(_, let missed):
            title(missed ? "Still got this one" : "Your card is open")
            if !missed { Text("Finish it whenever") }
        case .redraw:
            title("Pick your new card")
        case .locked(let first):
            title("\(person.name)’s cards come next")
            Text("After your first one with \(first.name)")
        case .first:
            title("Your first card")
            Text("It’s an easy one")
        case .mystery:
            title(person.world.theme.cardLine(person.name))
            Text("Your next card is ready")
        }
    }
}

/// The face-down card blinks once when Home opens.
struct BlinkingCard: View {
    var world = World.fridge
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shut = false
    @Environment(\.openingDone) private var openingDone
    /// Right after the opening, it winks back sooner.
    @State private var sawOpening = false

    var body: some View {
        CardBack(world: world)
            .overlay {
                // Lids over the two eyes of the drawing.
                HStack(spacing: 15) {
                    ForEach(0..<2, id: \.self) { _ in
                        Capsule().fill(.white).frame(width: 9, height: 9)
                            .overlay { Capsule().fill(Color.ink).frame(height: 2) }
                    }
                }
                .offset(y: -4.5)
                .opacity(shut ? 1 : 0)
            }
            .task(id: openingDone) {
                guard openingDone else { sawOpening = true; return }
                guard !reduceMotion else { return }
                try? await Task.sleep(for: .seconds(sawOpening ? 0.25 : 0.9))
                shut = true
                try? await Task.sleep(for: .seconds(0.2))
                shut = false
            }
    }
}

/// A one-line tip, shown until it's tapped away.
struct NudgeLine: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 0) {
            Button { model.turnOnNudges() } label: {
                Text("Nudges are off. Turn them on").font(.body(16, heavy: true))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            Button { model.change { $0.state.nudgeLineClosed = true } } label: {
                Image(systemName: "xmark").font(.footnote.weight(.black))
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel("Close")
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
        .padding(.leading, 16).padding(.trailing, 4)
        .background(.white, in: .rect(cornerRadius: 18))
    }
}

struct TipLine: View {
    let text: String
    let dismiss: () -> Void

    var body: some View {
        Button(action: dismiss) {
            HStack(spacing: 10) {
                Text(CardText.balanced(text)).font(.body(16, heavy: true)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "xmark").font(.footnote.weight(.black))
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(minHeight: 44)
            .background(.white, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Closes this tip")
        .accessibilityIdentifier("tip")
    }
}

struct PaceOffer: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            BodyText(text: "Want fewer nudges?", size: 18, heavy: true)
            BodyText(text: "Further apart, same streak. Change it anytime.")
            HStack(spacing: 11) {
                QuietButton(title: "Slow it down") {
                    model.change { $0.answerPaceOffer(slowDown: true) }
                }
                QuietButton(title: "Keep it as is") {
                    model.change { $0.answerPaceOffer(slowDown: false) }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .padding(16)
        .background(.white, in: .rect(cornerRadius: 22))
    }
}

/// The other world peeking in at the edge.
struct SideStrip: View {
    @Environment(\.shortScreen) private var short
    let person: Person
    let leading: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nudge: CGFloat = 0

    private var label: String {
        var text = "\(person.name)’s \(person.world.placeName)"
        if let weeks = model.game.quietWeeks(person) { text += ", quiet \(weeks) week\(weeks == 1 ? "" : "s")" }
        return text
    }

    private var isOpen: Bool { model.state.openCard(for: person.id) != nil }
    private var isReady: Bool { model.game.canFlip(person) }

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: leading ? 0 : 26, bottomLeadingRadius: leading ? 0 : 26,
            bottomTrailingRadius: leading ? 26 : 0, topTrailingRadius: leading ? 26 : 0)
        Button { model.swipe(leading ? -1 : 1) } label: {
            VStack(spacing: 10) {
                Image(systemName: leading ? "chevron.left" : "chevron.right").font(.title3.weight(.black)).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Spacer(minLength: 0)
                Color.clear.overlay {
                    GeometryReader { space in
                        Text(label)
                            .font(.custom("Nunito-ExtraBold", size: 15, relativeTo: .body))
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .lineLimit(1).minimumScaleFactor(0.75).truncationMode(.tail)
                            .frame(width: space.size.height)
                            .rotationEffect(.degrees(leading ? -90 : 90))
                            .position(x: space.size.width / 2, y: space.size.height / 2)
                    }
                }
                Spacer(minLength: 0)
                if isReady {
                    CardBack(world: person.world, width: 24, height: 33, border: 3, radius: 6)
                        .rotationEffect(.degrees(leading ? 6 : -6))
                } else if isOpen {
                    Circle().fill(person.world.ink).frame(width: 11, height: 11)
                } else if leading {
                    Art(name: "car", width: 34, height: 29)
                }
            }
            .padding(.vertical, 14)
            .frame(width: 46)
            .frame(minHeight: short ? 160 : 250, maxHeight: 306)
            .foregroundStyle(person.world.ink)
            .background(person.world.background, in: shape)
            .overlay { if person.world == model.currentPerson?.world { shape.stroke(person.world.ink, lineWidth: 2) } }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .offset(x: nudge)
        .accessibilityLabel("Go to \(label)\(isReady ? ", card ready" : isOpen ? ", card open" : "")")
        .accessibilityIdentifier("side strip")
        .task {
            // Nudges out on the first three visits, to hint at swiping.
            guard model.state.stripVisits < 3 else { return }
            model.change { $0.state.stripVisits += 1 }
            guard !reduceMotion else { return }
            try? await Task.sleep(for: .seconds(0.6))
            withAnimation(.easeOut(duration: 0.2)) { nudge = leading ? 9 : -9 }
            try? await Task.sleep(for: .seconds(0.2))
            withAnimation(.easeOut(duration: 0.3)) { nudge = 0 }
        }
    }
}

/// The fridge door or the garage wall with the newest finds.
struct HomeWorld: View {
    @Environment(\.shortScreen) private var short
    let person: Person
    var compact = false
    @Environment(AppModel.self) private var model

    var body: some View {
        let items = model.displays(for: person.id)
        VStack(alignment: .leading, spacing: compact ? 10 : 14) {
            header
            switch person.world.theme.find {
            case .note: fridge(items)
            case .tool: garage(items)
            default:
                PlaceFinds(world: person.world, items: items, compact: compact, open: open)
                    .padding(.horizontal, 4)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, person.world == .fridge ? 10 : 0)
        .padding(.top, person.world == .fridge ? (compact ? 10 : 14) : 4)
        .padding(.bottom, person.world == .fridge ? (compact ? 12 : 20) : 0)
        .frame(maxWidth: .infinity, minHeight: short ? 130 : compact ? 208 : 306, maxHeight: .infinity, alignment: .top)
        .background {
            if person.world == .fridge {
                RoundedRectangle(cornerRadius: 24).fill(Color.tealEdge)
                    .overlay(alignment: .top) {
                        RoundedRectangle(cornerRadius: 24).fill(Color.paleTeal).padding(.bottom, 7)
                    }
                    .overlay(alignment: .topTrailing) {
                        Capsule().fill(Color.ink).frame(width: 9, height: 120)
                            .padding(.trailing, 10).padding(.top, 48)
                    }
                    .accessibilityHidden(true)
            }
        }
    }

    private var header: some View {
        let title = person.world.theme.findsHeading(person.name)
        let dots = SeasonDots(
            season: person.season, done: person.finishedThisSeason,
            total: model.game.dealer.seasonLength(person, model.state),
            size: person.season == 1 ? 18 : 12, ink: person.world.theme.dotRing,
            emptyFill: person.world.theme.dotEmpty)
        let name = Text(title).font(.head(person.world == .garage ? 20 : 21, person.world)).lineLimit(2)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { styled(name).fixedSize(); Spacer(minLength: 0); dots.fixedSize() }
            VStack(alignment: .leading, spacing: 8) { styled(name); dots }
        }
        .padding(.leading, 4)
        .padding(.trailing, person.world == .fridge ? 8 : 0)
    }

    @ViewBuilder private func styled(_ text: some View) -> some View {
        if person.world == .garage {
            text.foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 7)
                .background(Color.red, in: .rect(cornerRadius: 9)).rotationEffect(.degrees(-1.5))
        } else {
            text
        }
    }

    private func open(_ item: FindDisplay) {
        model.overlay = item.find.isBlank ? .editFind(item.id) : .find(item.id)
    }

    @ViewBuilder private func fridge(_ items: [FindDisplay]) -> some View {
        if items.isEmpty {
            VStack(spacing: compact ? 6 : 10) {
                SmileyFace(world: person.world, size: compact ? 56 : 74)
                Text("Nothing up here yet").font(.head(21))
                BodyText(text: "Your first card goes here.", centered: true).padding(.horizontal, 18)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: compact ? 172 : 226)
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(Color.tealLine, style: StrokeStyle(lineWidth: 4, dash: [10, 8]))
            }
            .padding(.trailing, 20)
        } else {
            let tilts = [-2.0, 2, 1, 1.5]
            // The newest three, then any older note still waiting to be filled in.
            let newest = short ? 2 : 3
            let shown = Array(items.prefix(newest)) + items.dropFirst(newest).filter(\.find.isBlank).prefix(short ? 0 : 1)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 14) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { i, item in
                                        Button { open(item) } label: { PaperNote(item: item, height: short ? 84 : compact ? 90 : 112, tilt: tilts[i % 4]) }.buttonStyle(.plain)
                }
                if shown.count < (short ? 2 : 4) { EmptySlot(text: "Next one\ngoes here", height: short ? 84 : compact ? 90 : 112) }
            }
            .padding(.trailing, 12)
        }
    }

    @ViewBuilder private func garage(_ items: [FindDisplay]) -> some View {
        if items.isEmpty {
            VStack(spacing: 10) {
                SmileyFace(world: person.world, size: 74)
                Text("Nothing up here yet").font(.head(21, .garage))
                BodyText(text: "Your first card goes here.", centered: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 210)
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(Color.brown, style: StrokeStyle(lineWidth: 4, dash: [10, 8]))
            }
        } else {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3)) {
                ForEach(items.prefix(3)) { item in
                    Button { open(item) } label: { WallTool(item: item, artHeight: short ? 72 : 112) }.buttonStyle(.plain)
                }
            }
        }
    }
}

/// The three decks, or the lock when it isn't time to pick.
struct DeckShelf: View {
    @Environment(\.shortScreen) private var short
    let person: Person
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = true

    var body: some View {
        Group {
            if model.game.canFlip(person) {
                Group {
                    if person.world == .garage { toolbox } else { decks.padding(.horizontal, 20).padding(.bottom, 14) }
                }
                // The first time they can be picked, they pop in as if just unlocked.
                .scaleEffect(popped ? 1 : 0.6)
                .opacity(popped ? 1 : 0)
                .task {
                    guard model.state.seenDecks != true else { return }
                    model.change { $0.state.seenDecks = true }
                    guard !reduceMotion else { return }
                    popped = false
                    try? await Task.sleep(for: .seconds(0.35))
                    withAnimation(.spring(duration: 0.45, bounce: 0.45)) { popped = true }
                }
            } else {
                Button { model.startPick(person) } label: { locked }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20).padding(.bottom, 14)
            }
        }
    }

    private var locked: some View {
        HStack(spacing: 16) {
            Art(name: "lock", width: 44, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Decks are locked").font(.head(20, person.world))
                Text(CardText.balanced("Finish this card to pick your next one."))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(person.world.strong)
        .padding(.horizontal, 20).padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 104)
        .background(.white, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }

    private var decks: some View {
        let open = model.game.dealer.openDecks(person, model.state)
        // A deck with nothing left for this person isn't offered at all.
        let stocked = Set(model.game.dealer.remaining(person, model.state).map(\.deck))
        return VStack(alignment: .leading, spacing: 8) {
            Text("Or pick a deck").font(.head(20, person.world)).accessibilityAddTraits(.isHeader)
                .foregroundStyle(person.world.theme.deckHeading)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(Deck.allCases.filter { stocked.contains($0) }, id: \.self) { deck in
                        let available = open.contains(deck)
                        Button { model.startPick(person, deck: deck) } label: {
                            VStack(spacing: 4) {
                                if !available { Image(systemName: "lock.fill") }
                                Heading(text: deck.title(for: person), size: 16, world: person.world, centered: true, isHeader: false)
                            }
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: deck.color(in: person.world), text: deck.textColor,
                                                       radius: person.world.theme.deckRadius, minHeight: short ? 56 : 74))
                        // Three and a bit fit, so it's clear the row slides.
                        .containerRelativeFrame(.horizontal) { width, _ in max(0, (width - 30) / 3.25) }
                        .disabled(!available)
                        .opacity(available ? 1 : 0.45)
                        .accessibilityLabel(available ? deck.title(for: person) : "\(deck.title(for: person)), locked")
                        .accessibilityIdentifier(deck.title)
                    }
                }
                .padding(.bottom, 6)
            }
            .scrollIndicators(.hidden)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    /// The decks sit in a red toolbox on the garage floor.
    private var toolbox: some View {
        VStack(spacing: 0) {
            UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16)
                .strokeBorder(Color.brown, lineWidth: 9)
                .frame(width: 110, height: 34)
                .mask(alignment: .top) { Rectangle().frame(height: 26) }
                .frame(height: 26, alignment: .top)
                .accessibilityHidden(true)
                // No room for the handle on the smallest phones.
                .frame(height: short ? 0 : 26).opacity(short ? 0 : 1)
            decks
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.top, short ? 14 : 22).padding(.bottom, short ? 8 : 20)
                .background(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22)
                        .fill(Color.redShine)
                        .overlay {
                            UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22)
                                .fill(Color.red).padding(.top, 8)
                        }
                }
                .padding(.horizontal, 8)
        }
    }
}
