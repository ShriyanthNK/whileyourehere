import UIKit

/// Notices the next touch anywhere, without getting in its way.
final class TouchWatcher: UIGestureRecognizer {
    private var touched: () -> Void = {}
    private static var current: [TouchWatcher] = []

    static func watch(_ touched: @escaping () -> Void) {
        stop()
        for scene in UIApplication.shared.connectedScenes {
            for window in (scene as? UIWindowScene)?.windows ?? [] {
                let watcher = TouchWatcher(target: nil, action: nil)
                watcher.touched = touched
                watcher.cancelsTouchesInView = false
                watcher.delaysTouchesEnded = false
                window.addGestureRecognizer(watcher)
                current.append(watcher)
            }
        }
    }

    static func stop() {
        current.forEach { $0.view?.removeGestureRecognizer($0) }
        current = []
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
        touched()
    }
}
