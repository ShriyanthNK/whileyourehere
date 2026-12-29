import SwiftUI

@main
struct BeforeIKnewYouApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: AppModel

    init() {
        #if DEBUG
        _model = State(initialValue: DebugLaunch.model())
        #else
        _model = State(initialValue: AppModel(store: Store()))
        #endif
    }

    /// Only on a fresh start: this view tree is built once per launch.
    private var playsOpening: Bool {
        #if DEBUG
        // Screenshots and UI tests go straight in, unless they ask to see it.
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-noOpening") || DebugLaunch.argument("-screen") != nil
            && !arguments.contains("-opening") { return false }
        #endif
        return !AppDelegate.fromReminder
    }

    var body: some Scene {
        WindowGroup {
            OpeningContainer(plays: playsOpening) { RootView() }
                .environment(model)
                .onAppear {
                    AppDelegate.openCard = { model.openFromReminder() }
                    if AppDelegate.fromReminder { model.openFromReminder() }
                }
                .preferredColorScheme(.light)
                .tint(.ink)
                .onChange(of: scenePhase) { old, new in
                    if new != .active { model.cancelReviewWait() }
                    if new == .background {
                        model.paywallThisVisit = false
                        model.failedThisVisit = false
                    }
                    if new == .active && old == .background {
                        model.wake()
                        Task { await model.plan.refresh() }
                    }
                }
        }
    }
}
