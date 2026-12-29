import Foundation

enum AppInfo {
    /// The working title. The home screen name is the `APP_DISPLAY_NAME` build setting.
    static let name = "While You’re Here"
    /// Fill in once the app exists in App Store Connect. Until then "Rate the app" stays hidden.
    static let appStoreID = "6852844959"
    /// Where feedback goes. Until it's filled in, "Tell us what you think" stays hidden.
    static let feedbackEmail = "shriyanthnandakumar@gmail.com"

    /// A new email with the app version already written in. Never tied to the review pop-up.
    static var feedbackURL: URL? {
        guard !feedbackEmail.isEmpty else { return nil }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = feedbackEmail
        mail.queryItems = [.init(name: "subject", value: "\(name) feedback, version \(version)")]
        return mail.url
    }
}
