import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }

    static let ink = Color(hex: 0x173B3D)
    static let brown = Color(hex: 0x2B1A08)
    static let yellow = Color(hex: 0xFFC93F)
    static let pink = Color(hex: 0xFF5B8D)
    static let softPink = Color(hex: 0xFF9AC4)
    static let blue = Color(hex: 0x4AA3F0)
    static let paleBlue = Color(hex: 0xA9DDFF)
    static let purple = Color(hex: 0x7A5CF0)
    static let teal = Color(hex: 0x8FD6CB)
    static let paleTeal = Color(hex: 0xC4EFE8)
    static let tealEdge = Color(hex: 0x9DDCD2)
    static let tealLine = Color(hex: 0x4F9F95)
    static let mustard = Color(hex: 0xFFC845)
    static let pegDot = Color(hex: 0xDBA223)
    static let red = Color(hex: 0xD8321F)
    static let redShine = Color(hex: 0xEE5644)
    static let noteColors = [Color(hex: 0xFFF6C9), Color(hex: 0xFFD9E6), Color(hex: 0xD8E8FF),
                             Color(hex: 0xFFE0C2), Color(hex: 0xE6DCFF)]
    static let dotColors: [Color] = [.yellow, .pink, .blue, .purple]
}

/// The person's place decides the look.
extension World {
    var background: Color { theme.background }
    var ink: Color { theme.ink }
    var strong: Color { theme.strong }
    var button: Color { theme.button }
    var onButton: Color { theme.onButton }
    var cardBack: Color { theme.cardBack }
    var headingFont: String { theme.headingFont }
    /// Behind the season's end and the shared picture. The fridge and garage keep the purple.
    var partyFill: Color { self == .fridge || self == .garage ? .purple : theme.strong }
    /// "Keep going" and "{Name}'s turn" sit on purple, where purple or navy would sink.
    var turnFill: Color {
        switch self {
        case .records: .yellow
        case .campsite: theme.panel
        default: background
        }
    }
    var onTurnFill: Color {
        switch self {
        case .records: Color(hex: 0x3D2B00)
        case .campsite: theme.panelText
        default: ink
        }
    }
}

extension Deck {
    func color(in world: World) -> Color {
        switch self {
        case .loveStory: .pink
        case .beforeYouExisted: .blue
        case .dumbDecisions: world.theme.deckYellow
        case .foodStories: Color(hex: 0xFF8A5C)
        case .firstJobs: Color(hex: 0x6FD08C)
        case .growingUp: Color(hex: 0xB9A2FF)
        case .myAge: Color(hex: 0x5FD6D0)
        case .littleMe: Color(hex: 0xFFB3D1)
        case .rightNow: Color(hex: 0xC9E265)
        }
    }
    var textColor: Color {
        switch self {
        case .loveStory: Color(hex: 0x3D0418)
        case .beforeYouExisted: Color(hex: 0x06233F)
        case .dumbDecisions: Color(hex: 0x3D2B00)
        case .foodStories: Color(hex: 0x3D1400)
        case .firstJobs: Color(hex: 0x06301A)
        case .growingUp: Color(hex: 0x1F0A52)
        case .myAge: Color(hex: 0x063536)
        case .littleMe: Color(hex: 0x3D0418)
        case .rightNow: Color(hex: 0x263000)
        }
    }
}

extension Font {
    static func head(_ size: CGFloat, _ world: World = .fridge) -> Font {
        .custom(world.headingFont, size: size, relativeTo: size > 30 ? .largeTitle : .title2)
    }
    static func body(_ size: CGFloat = 16, heavy: Bool = false) -> Font {
        .custom(heavy ? "Nunito-ExtraBold" : "Nunito-Bold", size: size, relativeTo: .body)
    }
}
