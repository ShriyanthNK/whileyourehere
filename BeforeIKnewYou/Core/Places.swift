import Foundation

/// The places a person can have. The look of each is a `PlaceTheme`.
extension World {
    /// "old room", as it reads in a sentence.
    var placeName: String { self == .oldRoom ? "old room" : rawValue }

    private static let words: [(World, Set<String>)] = [
        (.garden, ["grandma", "granny", "gran", "grandmother", "grammy", "nana", "nani", "nonna", "oma",
                   "abuela", "ammamma", "paati", "patti", "ajji", "dadi", "lola", "yiayia", "bubbe", "halmoni"]),
        (.campsite, ["grandpa", "grandad", "granddad", "grandfather", "gramps", "grampa", "papaw", "nonno", "opa",
                     "abuelo", "thatha", "tatha", "ajoba", "lolo", "pappous", "zayde", "harabeoji"]),
        (.backyard, ["aunt", "auntie", "aunty", "tia", "tía", "atta", "chithi", "tante", "zia"]),
        (.records, ["uncle", "unc", "tio", "tío", "mamu", "chacha", "onkel", "zio"]),
    ]

    /// The place picked for someone, so nobody ever has to choose.
    static func starting(kind: PersonKind, name: String, used: [World]) -> World {
        if kind == .mom { return .fridge }
        if kind == .dad { return .garage }
        let said = Set(name.lowercased().split { !$0.isLetter }.map(String.init))
        if let match = words.first(where: { !$0.1.isDisjoint(with: said) }) { return match.0 }
        return allCases.first { !used.contains($0) } ?? .garden
    }

    /// Words for family, where "Mom before Mom" reads right. A first name would not.
    static func isFamilyTitle(_ name: String) -> Bool {
        let titles: Set<String> = ["mom", "mum", "mommy", "mummy", "mama", "mamma", "ma", "amma", "ammi", "mami",
                                   "nanna", "dad", "daddy", "papa", "pa", "appa", "abba", "baba", "papi", "pops"]
        let all = words.reduce(titles) { $0.union($1.1) }
        return name.lowercased().split { !$0.isLetter }.contains { all.contains(String($0)) }
    }
}
