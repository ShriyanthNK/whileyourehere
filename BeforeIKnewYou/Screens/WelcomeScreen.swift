import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(background: .softPink) {
            Spacer().frame(minHeight: 16, maxHeight: 84)
            CardPair(dealt: true).scaleEffect(1.25).frame(height: 190)
            Spacer().frame(minHeight: 24, maxHeight: 74)
            Heading(text: "You know them as mom and dad.", size: 41, centered: true)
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
