import SwiftUI

/// How a find is drawn and how it lands.
enum FindStyle { case note, tool, flower, shirt, album, poster, lantern, ticket }

/// What's behind the page.
enum Scenery { case plain, pegboard, garden, backyard, stripes, campsite, diner }

/// Everything that makes a place look and sound like itself. A new place is one of these and its art.
struct PlaceTheme {
    var background: Color
    /// Text written straight on the background.
    var ink: Color
    /// A dark shade for fills under white text, and for text on white.
    var strong: Color
    /// The card panel on Home.
    var panel: Color
    var panelText: Color
    var cardBack: Color
    var cardDot: Color
    /// The fridge and garage have drawn card backs; the others are made from the two colours above.
    var cardArt: String?
    var button: Color
    var onButton: Color
    /// A thin edge for a button that would melt into the page.
    var buttonRing: Color = .clear
    /// The main button on pages like saving a find.
    var primary: Color
    var onPrimary: Color = .white
    /// The accent on white cards, as in Settings.
    var accent: Color
    var onAccent: Color
    /// "I'm in", on the dark card-flip page.
    var flip: Color
    var onFlip: Color
    var namePill: Color
    var onNamePill: Color = .white
    var tabBar: Color
    var tabText: Color
    var tabSelected: Color = .yellow
    var tabSelectedText: Color
    var headingFont = "Baloo2-ExtraBold"
    var dotRing: Color
    var dotEmpty: Color = .white
    var scenery: Scenery = .plain
    var deckHeading: Color
    var deckRadius: CGFloat = 16
    var deckYellow: Color = .yellow
    var find: FindStyle
    /// The dashed "next one" outline.
    var slot: Color
    var avatar: Color
    var art: String
    var pickerFill: Color
    var pickerText: Color = Color(hex: 0x1B2440)

    // Words. `name` is whatever the person is called.
    var cardLine: (String) -> String
    var findsHeading: (String) -> String
    var saveButton: String
    var landed: String
}

extension World {
    var theme: PlaceTheme {
        switch self {
        case .fridge: .fridge
        case .garage: .garage
        case .garden: .garden
        case .backyard: .backyard
        case .records: .records
        case .oldRoom: .oldRoom
        case .campsite: .campsite
        case .diner: .diner
        }
    }
}

private let navy = Color(hex: 0x1B2440)

extension PlaceTheme {
    static let fridge = PlaceTheme(
        background: .teal, ink: .ink, strong: .ink, panel: .ink, panelText: .white,
        cardBack: .yellow, cardDot: .yellow, cardArt: "cardback-mom", button: .yellow, onButton: .ink,
        primary: .ink, accent: .yellow, onAccent: .ink, flip: .yellow, onFlip: .ink,
        namePill: .ink, tabBar: .white, tabText: .ink, tabSelectedText: .ink,
        dotRing: .ink, dotEmpty: .white.opacity(0.6), deckHeading: .ink, find: .note,
        slot: .tealLine, avatar: .softPink, art: "place-fridge", pickerFill: .teal,
        cardLine: { "\($0)’s mystery card" }, findsHeading: { "On \($0)’s fridge" },
        saveButton: "Put it on the fridge", landed: "It’s on the fridge!")

    static let garage = PlaceTheme(
        background: Color(hex: 0xFFEDB8), ink: .brown, strong: .brown, panel: .white, panelText: .brown,
        cardBack: .red, cardDot: .red, cardArt: "cardback-dad", button: .red, onButton: .white,
        primary: .brown, accent: .red, onAccent: .white, flip: .red, onFlip: .white,
        namePill: .brown, tabBar: .brown, tabText: .white, tabSelected: .mustard, tabSelectedText: .brown,
        headingFont: "LilitaOne", dotRing: .brown, scenery: .pegboard, deckHeading: .white, deckRadius: 10,
        deckYellow: .white, find: .tool, slot: .brown, avatar: .mustard, art: "place-garage", pickerFill: .mustard,
        cardLine: { "Get \($0) talking" }, findsHeading: { "On \($0)’s wall" },
        saveButton: "Put it on the wall", landed: "It’s on the wall!")

    static let garden = PlaceTheme(
        background: Color(hex: 0xBFE9FF), ink: Color(hex: 0x16401F), strong: Color(hex: 0x16401F),
        panel: Color(hex: 0x2C7A3A), panelText: .white,
        cardBack: Color(hex: 0xFF9D3C), cardDot: Color(hex: 0xFF8412),
        button: .yellow, onButton: Color(hex: 0x3D2B00), primary: Color(hex: 0x16401F),
        accent: .yellow, onAccent: Color(hex: 0x3D2B00), flip: .yellow, onFlip: Color(hex: 0x3D2B00),
        namePill: Color(hex: 0x16401F), tabBar: .white, tabText: Color(hex: 0x16401F),
        tabSelectedText: Color(hex: 0x16401F), dotRing: Color(hex: 0x16401F), scenery: .garden,
        deckHeading: Color(hex: 0x16401F), find: .flower, slot: Color(hex: 0x16401F),
        avatar: Color(hex: 0x8FD86F), art: "place-garden", pickerFill: Color(hex: 0xBFE9FF),
        cardLine: { "\($0)’s got stories" }, findsHeading: { "\($0)’s garden" },
        saveButton: "Plant it in the garden", landed: "It’s in the garden!")

    static let backyard = PlaceTheme(
        background: Color(hex: 0xFF8A5C), ink: Color(hex: 0x3D1503), strong: Color(hex: 0x3D1503),
        panel: .white, panelText: Color(hex: 0x3D1503),
        cardBack: Color(hex: 0x4AA3F0), cardDot: Color(hex: 0x2F8FE0),
        button: Color(hex: 0x3D1503), onButton: .white, primary: Color(hex: 0x3D1503),
        accent: Color(hex: 0x3D1503), onAccent: .white, flip: .white, onFlip: Color(hex: 0x3D1503),
        namePill: Color(hex: 0x3D1503), tabBar: .white, tabText: Color(hex: 0x3D1503),
        tabSelectedText: Color(hex: 0x3D1503), dotRing: Color(hex: 0x3D1503), scenery: .backyard,
        deckHeading: Color(hex: 0x3D1503), find: .shirt, slot: Color(hex: 0x3D1503),
        avatar: Color(hex: 0xFF8A5C), art: "place-backyard", pickerFill: Color(hex: 0xFF8A5C),
        cardLine: { "\($0) knows everything" }, findsHeading: { "On \($0)’s line" },
        saveButton: "Hang it on the line", landed: "It’s on the line!")

    static let records = PlaceTheme(
        background: Color(hex: 0x6A4BE0), ink: .white, strong: Color(hex: 0x2A1A70),
        panel: Color(hex: 0x2A1A70), panelText: .white,
        cardBack: Color(hex: 0xFF5B8D), cardDot: Color(hex: 0xFF3B76),
        button: .yellow, onButton: Color(hex: 0x3D2B00), primary: .yellow, onPrimary: Color(hex: 0x3D2B00),
        accent: .yellow, onAccent: Color(hex: 0x3D2B00), flip: .yellow, onFlip: Color(hex: 0x3D2B00),
        namePill: .white, onNamePill: Color(hex: 0x2A1A70), tabBar: Color(hex: 0x17122E), tabText: .white,
        tabSelectedText: Color(hex: 0x17122E), headingFont: "LilitaOne", dotRing: Color(hex: 0x17122E),
        deckHeading: .white, find: .album, slot: Color(hex: 0xC9BCFF),
        avatar: Color(hex: 0xFFD3E2), art: "place-records", pickerFill: Color(hex: 0x6A4BE0), pickerText: .white,
        cardLine: { "Play \($0)’s B-side" }, findsHeading: { "\($0)’s records" },
        saveButton: "Put it on the shelf", landed: "It’s on the shelf!")

    static let oldRoom = PlaceTheme(
        background: Color(hex: 0xFFB3C8), ink: Color(hex: 0x4D0B26), strong: Color(hex: 0x4D0B26),
        panel: .white, panelText: Color(hex: 0x4D0B26),
        cardBack: Color(hex: 0x7A5CF0), cardDot: Color(hex: 0x6544E6),
        button: Color(hex: 0xD81E5B), onButton: .white, primary: Color(hex: 0x4D0B26),
        accent: Color(hex: 0xD81E5B), onAccent: .white, flip: Color(hex: 0xD81E5B), onFlip: .white,
        namePill: Color(hex: 0x4D0B26), tabBar: .white, tabText: Color(hex: 0x4D0B26),
        tabSelectedText: Color(hex: 0x4D0B26), dotRing: Color(hex: 0x4D0B26), scenery: .stripes,
        deckHeading: Color(hex: 0x4D0B26), find: .poster, slot: Color(hex: 0x4D0B26),
        avatar: Color(hex: 0xFFB3C8), art: "place-old-room", pickerFill: Color(hex: 0xFFA5BE),
        cardLine: { World.isFamilyTitle($0) ? "\($0) before \($0)" : "\($0), way back" },
        findsHeading: { "\($0)’s old room" }, saveButton: "Tape it on the wall", landed: "It’s on the wall!")

    static let campsite = PlaceTheme(
        background: Color(hex: 0x24346E), ink: .white, strong: Color(hex: 0x1A2550),
        panel: Color(hex: 0xFF7D45), panelText: Color(hex: 0x2B0F02),
        cardBack: Color(hex: 0x45AD50), cardDot: Color(hex: 0x2F9A3D),
        button: Color(hex: 0x1A2550), onButton: .white, buttonRing: .white.opacity(0.7),
        primary: Color(hex: 0xFF7D45), onPrimary: Color(hex: 0x2B0F02),
        accent: Color(hex: 0x1A2550), onAccent: .white, flip: Color(hex: 0xFF7D45), onFlip: Color(hex: 0x2B0F02),
        namePill: .white, onNamePill: Color(hex: 0x1A2550), tabBar: Color(hex: 0x101942), tabText: .white,
        tabSelectedText: Color(hex: 0x101942), headingFont: "LilitaOne", dotRing: Color(hex: 0x101942),
        scenery: .campsite, deckHeading: .white, find: .lantern, slot: Color(hex: 0xE8D9B0),
        avatar: Color(hex: 0xFF7D45), art: "place-campsite", pickerFill: Color(hex: 0x24346E), pickerText: .white,
        cardLine: { "\($0)’s campfire story" }, findsHeading: { "By \($0)’s fire" },
        saveButton: "Hang it by the fire", landed: "It’s by the fire!")

    static let diner = PlaceTheme(
        background: Color(hex: 0xFFD6C9), ink: Color(hex: 0x5A0F0A), strong: Color(hex: 0x5A0F0A),
        panel: Color(hex: 0x1C7674), panelText: .white,
        cardBack: Color(hex: 0xD8321F), cardDot: Color(hex: 0xB92413),
        button: .white, onButton: Color(hex: 0x0F4C4A), buttonRing: Color(hex: 0x5A0F0A).opacity(0.35),
        primary: Color(hex: 0x1C7674), accent: Color(hex: 0x1C7674), onAccent: .white,
        flip: .white, onFlip: Color(hex: 0x0F4C4A), namePill: Color(hex: 0xD8321F),
        tabBar: Color(hex: 0x5A0F0A), tabText: .white, tabSelectedText: Color(hex: 0x5A0F0A),
        headingFont: "LilitaOne", dotRing: Color(hex: 0x5A0F0A), scenery: .diner, deckHeading: .white,
        find: .ticket, slot: Color(hex: 0x5A0F0A), avatar: Color(hex: 0xFFD6C9), art: "place-diner",
        pickerFill: Color(hex: 0xD8321F), pickerText: .white,
        cardLine: { "Order up, \($0)" }, findsHeading: { "\($0)’s orders" },
        saveButton: "Put it on the rail", landed: "Order’s up!")
}
