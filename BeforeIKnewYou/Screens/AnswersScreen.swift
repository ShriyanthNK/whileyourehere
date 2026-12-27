import SwiftUI

/// Changing the setup answers later.
struct AnswersScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let state = model.state
        let world = model.currentPerson?.world ?? .fridge
        Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
            HStack {
                CircleButton(kind: .back, label: "Back") { model.closeOverlay() }
                Spacer()
            }
            question("How old are you?", AgeGroup.allCases.map { ($0, $0.title) }, state.age) { value in
                set { $0.age = value }
            }
            question("Do you live with them?", Living.allCases.map { ($0, $0.title) }, state.living) { value in
                set { $0.living = value }
            }
            question("What gets in the way?", Obstacle.allCases.map { ($0, $0.title) }, state.obstacle) { value in
                set { $0.obstacle = value }
            }
        } footer: {
            BigButton(title: "Save", fill: world.theme.primary, text: world.theme.onPrimary, height: 62) { model.closeOverlay() }
        }
        .environment(\.world, world)
    }

    private func set(_ edit: (inout GameState) -> Void) {
        var copy = model.state
        edit(&copy)
        model.change { $0.setAnswers(age: copy.age, living: copy.living, obstacle: copy.obstacle, couple: copy.couple) }
    }

    private func question<V: Hashable>(_ title: String, _ options: [(V, String)], _ selected: V?,
                                       choose: @escaping (V) -> Void) -> some View {
        VStack(spacing: 9) {
            Heading(text: title, size: 24, world: model.currentPerson?.world ?? .fridge)
            ForEach(options, id: \.0) { option in
                ChoiceChip(title: option.1, selected: option.0 == selected) { choose(option.0) }
            }
        }
        .padding(.top, 24)
    }
}
