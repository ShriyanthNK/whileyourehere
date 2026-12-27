import SwiftUI

@main
struct BeforeIKnewYouApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: AppModel

    init() {
        #if DEBUG
        _model = State(initialValue: DebugLaunch.model())
        #else
        _model = State(initialValue: AppModel(store: Store()))
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.light)
                .tint(.ink)
                .onChange(of: scenePhase) { old, new in
                    if new == .active && old == .background { model.wake() }
                }
        }
    }
}
