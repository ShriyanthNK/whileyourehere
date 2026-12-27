import SwiftUI

/// Our own version of "are you sure" and "which one", in place of Apple's dialogs.
struct ChoiceSheet: View {
    struct Choice: Identifiable {
        let title: String
        var fill: Color = .ink
        var text: Color = .white
        let action: () -> Void
        var id: String { title }
    }

    let title: String
    var message: String?
    let world: World
    let choices: [Choice]
    var cancel = "Cancel"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BottomSheet(close: { dismiss() }) {
            SmileyFace(world: world, size: 56)
                .background(world.cardBack, in: .circle.inset(by: -10))
                .padding(.bottom, 10)
                .popIn(0.1, tilt: -25)
            Heading(text: title, size: 28, world: world, centered: true)
            if let message { BodyText(text: message, size: 17, centered: true) }
            ForEach(Array(choices.enumerated()), id: \.element.id) { index, choice in
                BigButton(title: choice.title, fill: choice.fill, text: choice.text, height: 60) {
                    choice.action()
                    dismiss()
                }
                .padding(.top, index == 0 ? 12 : 0)
            }
            LinkButton(title: cancel) { dismiss() }
        }
    }
}
