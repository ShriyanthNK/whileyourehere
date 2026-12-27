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

/// The person's world decides the look.
extension World {
    var background: Color { self == .fridge ? .teal : .mustard }
    var ink: Color { self == .fridge ? .ink : .brown }
    var button: Color { self == .fridge ? .yellow : .red }
    var onButton: Color { self == .fridge ? .ink : .white }
    var tabBar: Color { self == .fridge ? .white : .brown }
    var tabSelected: Color { self == .fridge ? .yellow : .mustard }
    var tabText: Color { self == .fridge ? .ink : .white }
    var cardBack: Color { self == .fridge ? .yellow : .red }
    var cardArt: String { self == .fridge ? "cardback-mom" : "cardback-dad" }
    var placeName: String { self == .fridge ? "fridge" : "garage" }
    var headingFont: String { self == .fridge ? "Baloo2-ExtraBold" : "LilitaOne" }
}

extension Deck {
    func color(in world: World) -> Color {
        switch self {
        case .loveStory: .pink
        case .beforeYouExisted: .blue
        case .dumbDecisions: world == .fridge ? .yellow : .white
        }
    }
    var textColor: Color {
        switch self {
        case .loveStory: Color(hex: 0x3D0418)
        case .beforeYouExisted: Color(hex: 0x06233F)
        case .dumbDecisions: Color(hex: 0x3D2B00)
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
