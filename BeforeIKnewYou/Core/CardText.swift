import Foundation

/// Loads the cards and fills in names and pronouns.
enum CardLibrary {
    static func load(from bundle: Bundle = .main) -> [Card] {
        guard let url = bundle.url(forResource: "Cards", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let cards = try? JSONDecoder().decode([Card].self, from: data)
        else { fatalError("Cards.json is missing or broken") }
        return cards
    }
}

enum CardText {
    /// Replaces `{name}`, `{sub}`, `{obj}`, `{pos}`, `{day}` and `{v:singular|plural}`.
    static func fill(_ template: String, name: String, pronoun: Pronoun, day: String = "next") -> String {
        var text = template
        while let start = text.range(of: "{v:"),
              let end = text.range(of: "}", range: start.upperBound..<text.endIndex) {
            let forms = text[start.upperBound..<end.lowerBound].split(separator: "|").map(String.init)
            let verb = pronoun == .they ? forms.last : forms.first
            text.replaceSubrange(start.lowerBound..<end.upperBound, with: verb ?? "")
        }
        for (token, value) in [("{sub}", pronoun.subject), ("{obj}", pronoun.object), ("{pos}", pronoun.possessive)] {
            text = text.replacing(token, with: value)
        }
        text = text.replacing("{day}", with: day)
        // "your mom" or "your dad" when that's what they're called, "your parent" otherwise.
        text = text.replacing("{role}", with: ["mom", "dad"].contains(name.lowercased()) ? name.lowercased() : "parent")
        // Capitalise before the name goes in, so a typed name keeps its own casing.
        if let first = text.first, first != "{" { text = first.uppercased() + text.dropFirst() }
        return text.replacing("{name}", with: name)
    }

    /// The line to say. The very first card gets shaped by what gets in the way.
    static func opener(_ card: Card, name: String, pronoun: Pronoun, obstacle: Obstacle?, isFirst: Bool) -> String {
        let line = fill(card.opener, name: name, pronoun: pronoun)
        return isFirst && obstacle == .awkward ? "This app is making me ask. " + line : line
    }

    static let thanks = "I never knew that, thanks for telling me."

    /// Keeps the last two words together so a line never ends with one word alone.
    static func balanced(_ text: String) -> String {
        guard let space = text.lastIndex(of: " ") else { return text }
        let tail = text[text.index(after: space)...]
        let head = text[..<space]
        // Two very long words stuck together would overflow instead.
        let previous = head.split(separator: " ").last?.count ?? 0
        guard head.contains(" "), tail.count + previous <= 18 else { return text }
        return head + "\u{00A0}" + tail
    }

    static func counted(_ number: Int) -> String {
        let words = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        return number >= 0 && number < words.count ? words[number] : "\(number)"
    }
}
