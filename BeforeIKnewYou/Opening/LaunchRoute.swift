import UIKit
import UserNotifications

/// Notices a launch or a tap that came from our reminder.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// True when the app was opened from a reminder, so the opening is skipped.
    static private(set) var fromReminder = false
    static var openCard: () -> Void = {}

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if options.notificationResponse != nil {
            Self.fromReminder = true
            Self.openCard()
        }
        return UISceneConfiguration(name: nil, sessionRole: session.role)
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        await MainActor.run {
            Self.fromReminder = true
            Self.openCard()
        }
    }
}
