import Foundation

/// What a shared season picture may say. What a parent told you stays private unless you choose it.
enum SeasonShare {
    /// Never their real name: only what they are to you.
    static func headline(count: Int, kind: PersonKind) -> String {
        let who = switch kind {
        case .mom: "my mom"
        case .dad: "my dad"
        case .other: "someone close to me"
        }
        return "\(count) \(count == 1 ? "thing" : "things") I never knew about \(who)"
    }

    /// Blank notes are left out altogether.
    static func included(_ finds: [Find]) -> [Find] { finds.filter { !$0.isBlank } }

    /// A Deep card's words are never offered.
    static func canShowWords(_ find: Find) -> Bool { !find.isBlank && find.level != .deep }

    /// Swaps any parent's real name out of words someone chose to show.
    static func scrub(_ words: String, people: [Person]) -> String {
        people.reduce(words) { text, person in
            let name = person.name.trimmed
            guard !name.isEmpty, !["mom", "dad"].contains(name.lowercased()) else { return text }
            let swap = person.kind == .mom ? "Mom" : person.kind == .dad ? "Dad" : "them"
            let pattern = "(?i)(?<![\\p{L}])" + NSRegularExpression.escapedPattern(for: name) + "(?![\\p{L}])"
            return text.replacingOccurrences(of: pattern, with: swap, options: .regularExpression)
        }
    }
}

/// The couple switch, saying who it means. Blank names fall back to Mom and Dad.
enum CoupleTitle {
    static func text(mom: String, dad: String, include: Bool = false) -> String {
        let her = mom.trimmed.isEmpty ? "Mom" : mom.trimmed
        let him = dad.trimmed.isEmpty ? "Dad" : dad.trimmed
        return "\(include ? "Include cards" : "Cards") about \(her) and \(him) as a couple"
    }
}
