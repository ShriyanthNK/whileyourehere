import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.shortScreen) private var short

    var body: some View {
        Page(background: .softPink) {
            Spacer().frame(minHeight: 4, maxHeight: 48)
            CardPile()
            Spacer().frame(minHeight: 12, maxHeight: 48)
            Heading(text: "You know them as mom and dad.", size: short ? 32 : 41, centered: true)
                .popIn(0.35, rise: 26)
            BodyText(text: "Get to know them as people.", size: 23, heavy: true, centered: true)
                .padding(.top, 16)
                .popIn(0.55)
            Spacer(minLength: 16)
        } footer: {
            BigButton(title: "Let’s go") { model.change { $0.state.setup.step = .card } }
                .popIn(0.7, rise: 30)
            BodyText(text: "Four quick taps. No account. It all stays on your phone.", centered: true)
                .padding(.top, 16)
        }
    }
}

/// The two card backs on the first page. Just the picture; the tapping is on the next one.
private struct CardPile: View {
    @Environment(\.shortScreen) private var short

    var body: some View {
        let width: CGFloat = short ? 146 : 184
        let height: CGFloat = short ? 178 : 232
        ZStack {
            CardBack(world: .garage, width: width, height: height)
                .rotationEffect(.degrees(10))
                .offset(x: 30)
            CardBack(world: .fridge, width: width, height: height)
                .rotationEffect(.degrees(-7))
                .offset(x: -18)
        }
        .frame(height: height + 24)
        .popIn(0.1, from: .deal)
        .accessibilityHidden(true)
    }
}

/// A page to itself for the first flip, so nobody goes past it.
struct FirstCardScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.shortScreen) private var short
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false

    var body: some View {
        Page(background: .softPink) {
            HStack {
                CircleButton(kind: .back, label: "Back") { model.change { $0.state.setup.step = .welcome } }
                Spacer()
            }
            Heading(text: "Here’s one to ask.", size: short ? 32 : 40, centered: true)
                .padding(.top, short ? 4 : 16)
            Spacer(minLength: 12)
            SampleCard(turned: $turned)
                .popIn(0.15, from: .deal)
            Spacer(minLength: 12)
        } footer: {
            // Holds its space, so nothing jumps when it arrives.
            BigButton(title: "Next") { model.change { $0.state.setup.step = .age } }
                .opacity(turned ? 1 : 0)
                .offset(y: turned || reduceMotion ? 0 : 24)
                .disabled(!turned)
                .accessibilityHidden(!turned)
                .animation(.spring(duration: 0.45, bounce: 0.35).delay(reduceMotion ? 0 : 0.9), value: turned)
        }
    }
}

/// Something to do before anything is asked of them: one tap turns a card over.
/// It's only a sample, so it saves nothing and isn't their free card.
struct SampleCard: View {
    @Binding var turned: Bool
    @Environment(\.shortScreen) private var short
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openingDone) private var openingDone
    /// The card starts to turn and falls back, to say it can be tapped.
    @State private var peek = false

    private var width: CGFloat { short ? 208 : 262 }
    private var height: CGFloat { short ? 262 : 344 }

    var body: some View {
        VStack(spacing: 14) {
            Button {
                Haptics.medium()
                withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6, bounce: 0.3)) {
                    turned.toggle()
                }
            } label: {
                ZStack {
                    CardBack(world: .garage, width: width * 0.86, height: height * 0.86)
                        .rotationEffect(.degrees(turned ? 16 : 9))
                        .offset(x: 30)
                    ZStack {
                        CardBack(world: .fridge, width: width, height: height)
                            .opacity(turned ? 0 : 1)
                        front
                            .opacity(turned ? 1 : 0)
                            .rotation3DEffect(.degrees(reduceMotion ? 0 : 180), axis: (0, 1, 0))
                    }
                    .rotation3DEffect(.degrees(turned && !reduceMotion ? 180 : 0), axis: (0, 1, 0))
                    .rotationEffect(.degrees(turned ? 0 : -7))
                }
                .rotation3DEffect(.degrees(peek && !turned ? 22 : 0), axis: (0, 1, 0))
                .frame(height: height + 16)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(turned ? "Sample card: When you were my age, how did you think your life would go?" : "Flip a sample card")
            .accessibilityIdentifier("sample card")
            Text(turned ? "Imagine the answer." : "Tap the card.")
                .font(.body(17, heavy: true))
                .accessibilityHidden(true)
        }
        // Every few seconds while it's face down. Turned over, they're reading it, so it stays put.
        .task(id: openingDone) {
            guard openingDone, !reduceMotion else { return }
            var wait = 1.6
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(wait))
                wait = 3
                guard !Task.isCancelled, !turned else { continue }
                withAnimation(.easeInOut(duration: 0.35)) { peek = true }
                try? await Task.sleep(for: .seconds(0.35))
                withAnimation(.easeInOut(duration: 0.35)) { peek = false }
            }
        }
        #if DEBUG
        // For screenshots of the other side.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-flipSample") { turned = true } }
        #endif
    }

    private var front: some View {
        VStack(spacing: 10) {
            Text("Ask mom or dad").font(.body(17, heavy: true))
            Art(name: "house", width: width * 0.5, height: height * 0.3)
            Text("When you were\nmy age, how did\nyou think your\nlife would go?")
                .font(.head(short ? 20 : 25, .fridge))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .foregroundStyle(Color.ink)
        .padding(16)
        .frame(width: width, height: height)
        .background(.white, in: .rect(cornerRadius: 24))
        .background { RoundedRectangle(cornerRadius: 24).fill(Color.ink.opacity(0.2)).offset(y: 6) }
    }
}
