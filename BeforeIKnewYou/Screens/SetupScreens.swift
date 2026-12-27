import SwiftUI

/// Back, four progress dots, and Skip.
struct SetupBar: View {
    let step: Int
    let back: () -> Void
    var skip: (() -> Void)?

    var body: some View {
        HStack {
            CircleButton(kind: .back, label: "Back", action: back)
            Spacer()
            HStack(spacing: 7) {
                ForEach(1...4, id: \.self) { i in
                    Capsule().fill(i <= step ? Color.ink : .white)
                        .frame(width: i == step ? 26 : 12, height: 12)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(step) of 4")
            Spacer()
            if let skip {
                Button(action: skip) {
                    Text("Skip").font(.body(16, heavy: true)).lineLimit(1).fixedSize()
                        .frame(minWidth: 46, minHeight: 46).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityIdentifier("Skip")
            } else {
                Color.clear.frame(width: 46, height: 46)
            }
        }
    }
}

/// How a piece arrives. Each setup page has its own.
enum Entrance {
    /// Pops up from just below.
    case rise
    /// Falls from the top and bounces.
    case drop
    /// Grows up out of the ground.
    case grow
    /// Slides in from a side.
    case left, right
    /// Flips down like a card on a board.
    case flip
    /// Turns over as if dealt.
    case deal
}

/// Brings a piece onto the page. Plays once; nothing loops.
struct PopIn: ViewModifier {
    var entrance = Entrance.rise
    var delay: Double = 0
    var rise: CGFloat = 18
    var tilt: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openingDone) private var openingDone
    @State private var shown = false
    /// Set when the page first appeared under the opening animation.
    @State private var covered = false

    func body(content: Content) -> some View {
        let there = shown || covered || reduceMotion || !openingDone
        content
            .scaleEffect(there || (entrance != .rise && entrance != .deal) ? 1 : 0.8)
            .scaleEffect(y: there || entrance != .grow ? 1 : 0.05, anchor: .bottom)
            .rotationEffect(.degrees(there || entrance != .rise ? 0 : tilt))
            .rotation3DEffect(.degrees(there || entrance != .flip ? 0 : -95), axis: (1, 0, 0), anchor: .top)
            .rotation3DEffect(.degrees(there || entrance != .deal ? 0 : -100), axis: (0, 1, 0))
            .offset(x: there ? 0 : entrance == .left ? -340 : entrance == .right ? 340 : 0,
                    y: there ? 0 : entrance == .rise ? rise : entrance == .drop ? -260 : 0)
            .opacity(shown || covered || !openingDone ? 1 : 0)
            .onAppear {
                guard openingDone else { covered = true; return }
                withAnimation(reduceMotion ? nil : .spring(duration: entrance == .rise ? 0.45 : 0.55,
                                                        bounce: entrance == .left || entrance == .right ? 0.2 : 0.4)
                    .delay(delay)) { shown = true }
            }
    }
}

extension View {
    func popIn(_ delay: Double = 0, rise: CGFloat = 18, tilt: Double = 0,
               from entrance: Entrance = .rise) -> some View {
        modifier(PopIn(entrance: entrance, delay: delay, rise: rise, tilt: tilt))
    }
}

/// One of the big white answer rows, each with its own small picture.
struct AnswerButton: View {
    let title: String
    let art: String
    let index: Int
    var selected = false
    var entrance = Entrance.rise
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let tiles: [Color] = [.yellow, .softPink, .paleBlue, .teal, .noteColors[4]]

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Group {
                    if art.hasPrefix("face-") {
                        SmileyFace(size: 32)
                    } else {
                        Art(name: art, width: 32, height: 32)
                    }
                }
                .frame(width: 46, height: 46)
                // 22-point button, 10-point gap.
                .background(Self.tiles[index % Self.tiles.count], in: .rect(cornerRadius: 12))
                    .rotationEffect(.degrees(selected && !reduceMotion ? 14 : index.isMultiple(of: 2) ? -5 : 5))
                    .scaleEffect(selected && !reduceMotion ? 1.18 : 1)
                    .animation(.spring(duration: 0.3, bounce: 0.6), value: selected)
                Text(title).font(.body(20, heavy: true)).frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(ChunkyButtonStyle(fill: selected ? .ink : .white, text: selected ? .white : .ink,
                                       radius: 22, minHeight: 64))
        .popIn(0.12 + Double(index) * (entrance == .flip ? 0.09 : 0.06), rise: 24, tilt: index.isMultiple(of: 2) ? -3 : 3,
               from: entrance == .left && !index.isMultiple(of: 2) ? .right : entrance)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(title)
    }
}

/// A question with a drawing and a column of answers.
struct QuestionScreen<Value: Hashable, Drawing: View>: View {
    let step: Int
    let background: Color
    let title: String
    let subtitle: String
    let options: [(Value, String, String)]
    let selected: Value?
    let back: () -> Void
    let choose: (Value?) -> Void
    var drawingEntrance = Entrance.drop
    var answerEntrance = Entrance.rise
    @ViewBuilder var drawing: Drawing
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The answer just tapped, held for a beat so it can be seen.
    @State private var picked: Value?

    var body: some View {
        Page(background: background) {
            SetupBar(step: step, back: back) { choose(nil) }
            drawing
                .scaleEffect(picked == nil || reduceMotion ? 1 : 1.12)
                .rotationEffect(.degrees(picked == nil || reduceMotion ? 0 : -6))
                .animation(.spring(duration: 0.3, bounce: 0.6), value: picked)
                .popIn(0.05, from: drawingEntrance)
                .frame(minHeight: 140, maxHeight: .infinity).accessibilityHidden(true)
            Heading(text: title).padding(.top, 10)
            BodyText(text: subtitle).padding(.top, 8)
            VStack(spacing: 11) {
                ForEach(Array(options.enumerated()), id: \.element.0) { index, option in
                    AnswerButton(title: option.1, art: option.2, index: index,
                                 selected: option.0 == (picked ?? selected), entrance: answerEntrance) { tap(option.0) }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 14)
        } footer: {
            EmptyView()
        }
    }

    private func tap(_ value: Value) {
        guard picked == nil else { return }
        picked = value
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 260))
            choose(value)
            picked = nil
        }
    }
}

extension SetupStep {
    var order: Int { SetupStep.allCases.firstIndex(of: self) ?? 0 }
}

/// The setup pages, sliding forward and back like pages.
struct SetupFlow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The page shown last, to tell which way we're going.
    @State private var previous: SetupStep?

    private func move(_ step: SetupStep) { model.change { $0.state.setup.step = step } }

    var body: some View {
        let step = model.state.setup.step
        let forward = step.order >= (previous ?? step).order
        ZStack {
            page(step)
                .id(step)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .move(edge: forward ? .trailing : .leading), removal: .opacity))
        }
        .animation(.easeOut(duration: 0.3), value: step)
        .onChange(of: step, initial: true) { _, new in previous = new }
    }

    @ViewBuilder private func page(_ step: SetupStep) -> some View {
        let draft = model.state.setup
        switch step {
        case .welcome, .done:
            WelcomeScreen()
        case .age:
            QuestionScreen(step: 1, background: .yellow, title: "How old are you?",
                           subtitle: "So your cards fit where you are in life.",
                           options: AgeGroup.allCases.map { ($0, $0.title, $0.art) }, selected: draft.age,
                           back: { move(.welcome) },
                           choose: { value in model.change { $0.state.setup.age = value; $0.state.setup.step = .living } }) {
                Art(name: "cake", width: 150, height: 134)
            }
        case .living:
            QuestionScreen(step: 2, background: .teal, title: "Do you live with them?",
                           subtitle: "So we know if you can ask in person.",
                           options: Living.allCases.map { ($0, $0.title, $0.art) }, selected: draft.living,
                           back: { move(.age) },
                           choose: { value in model.change { $0.state.setup.living = value; $0.state.setup.step = .who } },
                           drawingEntrance: .grow, answerEntrance: .left) {
                Art(name: "house", width: 190, height: 160)
            }
        case .who:
            WhoScreen()
        case .obstacle:
            QuestionScreen(step: 4, background: .softPink, title: "What gets in the way?",
                           subtitle: "Your first card will work around it.",
                           options: Obstacle.allCases.map { ($0, $0.title, $0.art) }, selected: draft.obstacle,
                           back: { move(.who) },
                           choose: { value in model.change { $0.state.setup.obstacle = value; $0.state.setup.step = .ready } },
                           drawingEntrance: .deal, answerEntrance: .flip) {
                SmileyFace(reaction: .wink, size: 130, delay: 0.7)
            }
        case .ready:
            ReadyScreen()
        }
    }
}

extension AgeGroup {
    var art: String {
        switch self {
        case .teen: "bus"
        case .young: "tape"
        case .twenties: "bulb"
        case .older: "record"
        }
    }
}

extension Living {
    var art: String {
        switch self {
        case .yes: "house"
        case .no: "car"
        case .sometimes: "bus"
        }
    }
}

extension Obstacle {
    var art: String {
        switch self {
        case .awkward: "face-surprised"
        case .unsure: "bulb"
        case .busy: "bus"
        case .distant: "fish"
        case .curious: "face-smile"
        }
    }
}

/// One of the four people to pick, drawn as a tile with its place on it.
struct WhoTile: View {
    let who: Who
    let index: Int
    let selected: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var art: [String] {
        switch who {
        case .mom: ["fridge"]
        case .dad: ["garage"]
        case .both: ["fridge", "garage"]
        case .other: ["face-smile"]
        }
    }

    private var fill: Color {
        switch who {
        case .mom: .teal
        case .dad: .mustard
        case .both: .softPink
        case .other: .yellow
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(art, id: \.self) { name in
                        if name == "face-smile" {
                            SmileyFace(size: 48).background(Color.yellow, in: .circle.inset(by: -4))
                        } else {
                            Art(name: name, width: art.count > 1 ? 44 : 62, height: 48)
                        }
                    }
                }
                .rotationEffect(.degrees(selected && !reduceMotion ? -7 : 0))
                .scaleEffect(selected && !reduceMotion ? 1.14 : 1)
                Text(who.title).font(.body(19, heavy: true)).lineLimit(1).minimumScaleFactor(0.7)
                    .foregroundStyle(Color.ink)
            }
            .padding(.vertical, 12).padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 112)
            .background(selected ? fill : .white, in: .rect(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24).strokeBorder(Color.ink, lineWidth: selected ? 5 : 0)
            }
            .contentShape(.rect(cornerRadius: 24))
            .animation(.spring(duration: 0.3, bounce: 0.55), value: selected)
        }
        .buttonStyle(.plain)
        .popIn(0.12 + Double(index) * 0.09, from: .deal)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(who.title)
    }
}

/// A labelled text field in the chunky style.
struct NameField: View {
    let label: String
    let prompt: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.body(16, heavy: true))
            TextField(prompt, text: $text)
                .font(.body(19, heavy: true))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .padding(.horizontal, 14)
                .frame(minHeight: 52)
                .background(.white, in: .rect(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
                .accessibilityLabel(label)
                .accessibilityIdentifier(label)
        }
    }
}

struct ChoiceChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    @Environment(\.world) private var world

    var body: some View {
        Button(action: action) {
            Text(title).font(.body(19, heavy: true)).multilineTextAlignment(.center)
                .foregroundStyle(selected ? .white : Color.ink)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(selected ? world.ink : .white, in: .rect(cornerRadius: 20))
                .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(title)
    }
}

struct PlacePicker: View {
    @Binding var world: World
    var compact = false

    var body: some View {
        HStack(spacing: 12) {
            ForEach([World.fridge, .garage], id: \.self) { place in
                Button { world = place } label: {
                    VStack(spacing: compact ? 6 : 12) {
                        Art(name: place.placeName, width: compact ? 70 : 120, height: compact ? 52 : 96)
                        Text("The \(place.placeName)").font(.body(18, heavy: true))
                    }
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: compact ? 104 : 172)
                    .background(place == .fridge ? Color.white : .mustard, in: .rect(cornerRadius: 26))
                    .overlay {
                        if world == place {
                            RoundedRectangle(cornerRadius: 26).strokeBorder(Color.ink, lineWidth: 6)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(world == place ? .isSelected : [])
                .accessibilityIdentifier("The \(place.placeName)")
            }
        }
    }
}

struct PronounPicker: View {
    @Binding var pronoun: Pronoun

    var body: some View {
        HStack(spacing: 9) {
            ForEach(Pronoun.allCases, id: \.self) { value in
                ChoiceChip(title: value.rawValue.capitalized, selected: pronoun == value) { pronoun = value }
            }
        }
    }
}

struct WhoScreen: View {
    @Environment(AppModel.self) private var model

    private func binding<T>(_ path: WritableKeyPath<SetupDraft, T>) -> Binding<T> {
        Binding(get: { model.state.setup[keyPath: path] },
                set: { value in model.change { $0.state.setup[keyPath: path] = value } })
    }

    var body: some View {
        let draft = model.state.setup
        let canGo = draft.who != nil && (draft.who != .other || !draft.otherName.trimmed.isEmpty)
        // Everything hangs from the top, so picking someone never moves what's already there.
        Page(background: .paleBlue) {
            SetupBar(step: 3, back: { model.change { $0.state.setup.step = .living } })
            Heading(text: "Who do you want to get to know?").padding(.top, 26)
            BodyText(text: "Tap a name to change it.").padding(.top, 8)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 11), GridItem(.flexible())], spacing: 11) {
                ForEach(Array(Who.allCases.enumerated()), id: \.element) { index, who in
                    WhoTile(who: who, index: index, selected: draft.who == who) {
                        model.change { $0.state.setup.who = who }
                    }
                }
            }
            .padding(.top, 20)
            VStack(spacing: 11) {
                switch draft.who {
                case .mom:
                    NameField(label: "Call her", prompt: "Mom", text: binding(\.momName))
                case .dad:
                    NameField(label: "Call him", prompt: "Dad", text: binding(\.dadName))
                case .both:
                    HStack(spacing: 11) {
                        NameField(label: "Call her", prompt: "Mom", text: binding(\.momName))
                        NameField(label: "Call him", prompt: "Dad", text: binding(\.dadName))
                    }
                    SwitchRow(title: CoupleTitle.text(mom: draft.momName, dad: draft.dadName, include: true),
                              isOn: binding(\.couple))
                        .background(.white, in: .rect(cornerRadius: 20))
                case .other:
                    NameField(label: "Their name", prompt: "What you call them", text: binding(\.otherName))
                    PronounPicker(pronoun: binding(\.otherPronoun))
                    PlacePicker(world: binding(\.otherWorld), compact: true)
                case nil:
                    EmptyView()
                }
            }
            .id(draft.who)
            .transition(.opacity)
            .padding(.top, 16)
            .padding(.bottom, 14)
            .animation(.easeOut(duration: 0.2), value: draft.who)
            Spacer(minLength: 0)
        } footer: {
            BigButton(title: "Next", height: 60) { model.change { $0.state.setup.step = .obstacle } }
                .disabled(!canGo)
                .opacity(canGo ? 1 : 0.4)
        }
    }
}
