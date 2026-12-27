import SwiftUI

/// Gives way a little under the finger.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

extension Animation {
    /// For the highlight that glides to whatever was just picked.
    static let glide = Animation.snappy(duration: 0.3, extraBounce: 0.12)
}

/// Going from one person to another slides their whole place in, the way you swiped.
struct PersonSlide<Content: View>: View {
    let person: Person
    @ViewBuilder var content: (Person) -> Content
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shownID: UUID?
    @State private var edge = Edge.trailing

    var body: some View {
        let shown = model.state.person(shownID) ?? person
        ZStack {
            content(shown)
                .id(shown.id)
                .transition(reduceMotion ? .opacity : .push(from: edge))
        }
        .onChange(of: person.id, initial: true) { old, new in
            guard old != new else { shownID = new; return }
            let order = model.state.people.map(\.id)
            // A swipe says which way; the menu goes by who sits where.
            let forward = model.swipeStep != 0 ? model.swipeStep > 0
                : (order.firstIndex(of: new) ?? 0) > (order.firstIndex(of: old) ?? 0)
            model.swipeStep = 0
            edge = forward ? .trailing : .leading
            // Next turn, so the page leaving already knows which way to go.
            Task { @MainActor in
                withAnimation(.snappy(duration: 0.42)) { shownID = new }
            }
        }
    }
}
