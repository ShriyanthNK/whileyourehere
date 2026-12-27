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

    private static let parentTitles: Set<String> = ["mom", "mum", "mommy", "mummy", "mama", "mamma", "ma", "amma", "ammi",
        "mami", "nanna", "dad", "daddy", "papa", "pa", "appa", "abba", "baba", "papi", "pops", "stepmom", "stepdad"]

    private static func says(_ name: String, _ titles: Set<String>) -> Bool {
        name.lowercased().split { !$0.isLetter }.contains { titles.contains(String($0)) }
    }

    static func isParentTitle(_ name: String) -> Bool { says(name, parentTitles) }

    /// Grandparents, aunts and uncles.
    static func isElderTitle(_ name: String) -> Bool { says(name, words.reduce([]) { $0.union($1.1) }) }

    /// Mom and Dad are known. Anyone else is what you said, or failing that what their name suggests.
    static func relation(of person: Person) -> Relation {
        if person.kind != .other { return .parent }
        if let said = person.relation { return said }
        return isParentTitle(person.name) ? .parent : isElderTitle(person.name) ? .elder : .friend
    }

    /// Words for family, where "Mom before Mom" reads right. A first name would not.
    static func isFamilyTitle(_ name: String) -> Bool { isParentTitle(name) || isElderTitle(name) }
}
