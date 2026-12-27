import SwiftUI

/// Every move to another page: a picture of the one being left slides off the one arriving.
struct Leaving: Equatable {
    let id = UUID()
    let image: UIImage
    /// Going deeper slides it off to the left; going back, to the right.
    let forward: Bool
}

/// Which page is showing, and how deep it is.
struct PageID: Equatable {
    let name: String
    let depth: Int

    static func of(_ state: GameState, overlay: Overlay?) -> PageID {
        // Setup turns its own pages.
        if state.setup.step != .done { return PageID(name: "setup", depth: 0) }
        if let overlay { return PageID(name: "\(overlay)", depth: 8) }
        let depth = switch state.route {
        case .tabs: 1
        case .pick: 2
        case .mission: 3
        case .sent: 4
        case .save: 5
        case .itsUp: 6
        case .remind, .seasonDone: 7
        }
        return PageID(name: "\(state.route)", depth: depth)
    }
}

struct LeavingPage: View {
    let leaving: Leaving
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var gone = false

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: leaving.image).resizable()
                .clipShape(.rect(cornerRadius: gone && !reduceMotion ? 44 : 0))
                .shadow(color: .black.opacity(0.22), radius: 18)
                .scaleEffect(gone && !reduceMotion ? 0.92 : 1)
                .offset(x: gone && !reduceMotion ? (leaving.forward ? -1 : 1) * (proxy.size.width + 40) : 0)
                .opacity(gone && reduceMotion ? 0 : 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            // Let the picture be drawn where it is first, or there's nothing to move from.
            try? await Task.sleep(for: .milliseconds(30))
            withAnimation(.snappy(duration: reduceMotion ? 0.2 : 0.38)) { gone = true } completion: { done() }
        }
    }
}
