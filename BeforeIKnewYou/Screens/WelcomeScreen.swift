import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.shortScreen) private var short

    var body: some View {
        Page(background: .softPink) {
            Spacer().frame(minHeight: 4, maxHeight: 48)
            SampleCard()
            Spacer().frame(minHeight: 12, maxHeight: 48)
            Heading(text: "You know them as mom and dad.", size: short ? 32 : 41, centered: true)
                .popIn(0.35, rise: 26)
            BodyText(text: "Get to know them as people.", size: 23, heavy: true, centered: true)
                .padding(.top, 16)
                .popIn(0.55)
            Spacer(minLength: 16)
        } footer: {
            BigButton(title: "Let’s go") { model.change { $0.state.setup.step = .age } }
                .popIn(0.7, rise: 30)
            BodyText(text: "Four quick taps. No account. It all stays on your phone.", centered: true)
                .padding(.top, 16)
        }
    }
}

/// Something to do before anything is asked of them: one tap turns a card over.
/// It's only a sample, so it saves nothing and isn't their free card.
struct SampleCard: View {
    @Environment(\.shortScreen) private var short
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openingDone) private var openingDone
    @State private var turned = false
    /// The card starts to turn and falls back, to say it can be tapped.
    @State private var peek = false

    private var width: CGFloat { short ? 170 : 208 }
    private var height: CGFloat { short ? 206 : 262 }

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
                        .offset(x: 46)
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
            HStack(alignment: .top, spacing: 12) {
                arrow("arrow.turn.left.up")
                Text(turned ? "Imagine the answer." : "Tap the card.")
                    .font(.body(17, heavy: true))
                    .padding(.top, 6)
                arrow("arrow.turn.right.up")
            }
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

    /// Points from the words up to the card. Gone once it's turned, without moving anything.
    private func arrow(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 24, weight: .heavy))
            .opacity(turned ? 0 : 1)
    }

    private var front: some View {
        VStack(spacing: 10) {
            Text("Ask mom or dad").font(.body(15, heavy: true))
            Art(name: "house", width: width * 0.5, height: height * 0.3)
            Text("When you were\nmy age, how did\nyou think your\nlife would go?")
                .font(.head(short ? 16 : 18, .fridge))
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
