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

/// One of the big white answer rows, sliding up in order.
struct AnswerButton: View {
    let title: String
    let index: Int
    var selected = false
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        Button(action: action) {
            Text(title).font(.body(20, heavy: true)).frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading).padding(.horizontal, 10)
        }
        .buttonStyle(ChunkyButtonStyle(fill: selected ? .ink : .white, text: selected ? .white : .ink,
                                       radius: 22, minHeight: 64))
        .offset(y: shown || reduceMotion ? 0 : 14)
        .opacity(shown ? 1 : 0)
        .onAppear {
            withAnimation(.easeOut(duration: reduceMotion ? 0 : 0.24).delay(reduceMotion ? 0 : Double(index) * 0.04)) {
                shown = true
            }
        }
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
    let options: [(Value, String)]
    let selected: Value?
    let back: () -> Void
    let choose: (Value?) -> Void
    @ViewBuilder var drawing: Drawing

    var body: some View {
        Page(background: background) {
            SetupBar(step: step, back: back) { choose(nil) }
            drawing.frame(minHeight: 140, maxHeight: .infinity).accessibilityHidden(true)
            Heading(text: title).padding(.top, 10)
            BodyText(text: subtitle).padding(.top, 8)
            VStack(spacing: 11) {
                ForEach(Array(options.enumerated()), id: \.element.0) { index, option in
                    AnswerButton(title: option.1, index: index, selected: option.0 == selected) { choose(option.0) }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 14)
        } footer: {
            EmptyView()
        }
    }
}

struct SetupFlow: View {
    @Environment(AppModel.self) private var model

    private func move(_ step: SetupStep) { model.change { $0.state.setup.step = step } }

    var body: some View {
        let draft = model.state.setup
        switch draft.step {
        case .welcome, .done:
            WelcomeScreen()
        case .age:
            QuestionScreen(step: 1, background: .yellow, title: "How old are you?",
                           subtitle: "So your cards fit where you are in life.",
                           options: AgeGroup.allCases.map { ($0, $0.title) }, selected: draft.age,
                           back: { move(.welcome) },
                           choose: { value in model.change { $0.state.setup.age = value; $0.state.setup.step = .living } }) {
                Art(name: "cake", width: 150, height: 134)
            }
            .id(draft.step)
        case .living:
            QuestionScreen(step: 2, background: .teal, title: "Do you live with them?",
                           subtitle: "So we know if you can ask in person.",
                           options: Living.allCases.map { ($0, $0.title) }, selected: draft.living,
                           back: { move(.age) },
                           choose: { value in model.change { $0.state.setup.living = value; $0.state.setup.step = .who } }) {
                Art(name: "house", width: 190, height: 160)
            }
            .id(draft.step)
        case .who:
            WhoScreen()
        case .obstacle:
            QuestionScreen(step: 4, background: .softPink, title: "What gets in the way?",
                           subtitle: "Your first card will work around it.",
                           options: Obstacle.allCases.map { ($0, $0.title) }, selected: draft.obstacle,
                           back: { move(.who) },
                           choose: { value in model.change { $0.state.setup.obstacle = value; $0.state.setup.step = .ready } }) {
                Art(name: "awkward-bubble", width: 210, height: 166)
            }
            .id(draft.step)
        case .ready:
            ReadyScreen()
        }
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

    var body: some View {
        Button(action: action) {
            Text(title).font(.body(19, heavy: true)).multilineTextAlignment(.center)
                .foregroundStyle(selected ? .white : Color.ink)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(selected ? Color.ink : .white, in: .rect(cornerRadius: 20))
                .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(title)
    }
}

struct PlacePicker: View {
    @Binding var world: World

    var body: some View {
        HStack(spacing: 12) {
            ForEach([World.fridge, .garage], id: \.self) { place in
                Button { world = place } label: {
                    VStack(spacing: 12) {
                        Art(name: place.placeName, width: 120, height: 96)
                        Text("The \(place.placeName)").font(.body(18, heavy: true))
                    }
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 172)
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
        Page(background: .paleBlue) {
            SetupBar(step: 3, back: { model.change { $0.state.setup.step = .living } })
            if draft.who != .other {
                CardPair().frame(minHeight: 176, maxHeight: .infinity)
            }
            Heading(text: "Who do you want to get to know?").padding(.top, 10)
            BodyText(text: "Tap a name to change it.").padding(.top, 8)
            VStack(spacing: 11) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 11), GridItem(.flexible())], spacing: 11) {
                    ForEach(Who.allCases, id: \.self) { who in
                        ChoiceChip(title: who.title, selected: draft.who == who) {
                            model.change { $0.state.setup.who = who }
                        }
                    }
                }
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
                    SwitchRow(title: "Include cards about them as a couple", isOn: binding(\.couple))
                        .background(.white, in: .rect(cornerRadius: 20))
                case .other:
                    NameField(label: "Their name", prompt: "What you call them", text: binding(\.otherName))
                    PronounPicker(pronoun: binding(\.otherPronoun))
                    PlacePicker(world: binding(\.otherWorld))
                case nil:
                    EmptyView()
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 14)
        } footer: {
            BigButton(title: "Next", height: 60) { model.change { $0.state.setup.step = .obstacle } }
                .disabled(!canGo)
                .opacity(canGo ? 1 : 0.4)
        }
    }
}
