import Foundation

enum AppInfo {
    /// The working title. The home screen name is the `APP_DISPLAY_NAME` build setting.
    static let name = "While You’re Here"
    /// For "Rate the app", which opens the review page on the App Store.
    static let appStoreID = "6852844959"
    /// Everything is unlocked and nothing is sold. Set to false to bring the paywall and plans back.
    static let freeForEveryone = true
    /// Where feedback goes.
    static let feedbackEmail = "shriyanthnandakumar@gmail.com"
    static var feedbackSubject: String { "\(name) feedback" }

    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }
    static var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "" }

    /// What they typed, then the two versions. Nothing from the app's saved things ever goes in.
    static func feedbackBody(_ message: String, appVersion: String, iosVersion: String) -> String {
        "\(message.trimmingCharacters(in: .whitespacesAndNewlines))\n\nApp version: \(appVersion)\niOS version: \(iosVersion)"
    }
}
