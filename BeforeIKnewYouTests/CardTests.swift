import Testing
import UIKit
@testable import BeforeIKnewYou

struct CardTests {
    @Test func cardsAreUnique() {
        #expect(cards.count == 171)
        #expect(Set(cards.map(\.id)).count == 171)
        #expect(Set(cards.map(\.mission)).count == 171)
        #expect(Set(cards.map(\.opener)).count == 171)
    }

    @Test(arguments: Deck.allCases)
    func deckMix(deck: Deck) {
        let inDeck = cards.filter { $0.deck == deck }
        for level in Level.allCases { #expect(inDeck.contains { $0.level == level }) }
        #expect(inDeck.count { $0.worksByText } >= inDeck.count - 3)
    }

    @Test(arguments: [Obstacle.awkward, .unsure, .busy, .distant])
    func firstCardsPerObstacle(obstacle: Obstacle) {
        let matching = cards.filter { $0.firstCardFor.contains(obstacle) }
        #expect(matching.count >= 3)
        #expect(matching.allSatisfy { $0.level == .light })
        for deck in Deck.allCases.prefix(3) { #expect(matching.contains { $0.deck == deck }) }
    }

    @Test(arguments: Deck.allCases)
    func universalCards(deck: Deck) {
        func universal(_ c: Card) -> Bool {
            Set(c.ages) == Set(AgeGroup.allCases) && !c.needsInPerson && c.worksByText && !c.aboutCouple
        }
        let inDeck = cards.filter { $0.deck == deck }
        #expect(inDeck.filter { !$0.firstCardFor.isEmpty }.allSatisfy(universal))
        #expect(inDeck.contains { $0.level == .deep && universal($0) })
    }

    @Test func everyFieldIsFilledAndEveryIconExists() {
        for card in cards {
            for text in [card.mission, card.shortTitle, card.opener, card.followUp, card.warmUp, card.reminder] {
                #expect(text.isEmpty == false, "\(card.id)")
                for pronoun in Pronoun.allCases {
                    let filled = CardText.fill(text, name: "Linda", pronoun: pronoun)
                    #expect(filled.contains("{") == false, "\(card.id): \(filled)")
                }
            }
            #expect(card.ages.isEmpty == false)
            #expect(UIImage(named: card.icon) != nil, "\(card.id) icon \(card.icon)")
        }
    }

    @Test func verbsAgree() {
        #expect(CardText.fill("before {sub} {v:was|were} your parent", name: "A", pronoun: .they) == "Before they were your parent")
        #expect(CardText.fill("before {sub} {v:was|were} your parent", name: "A", pronoun: .he) == "Before he was your parent")
    }

    @Test func awkwardFirstOpenerSaysTheAppMadeYou() {
        let card = cards[0]
        let line = CardText.opener(card, name: "Mom", pronoun: .she, obstacle: .awkward, isFirst: true)
        #expect(line.hasPrefix("This app is making me ask"))
        #expect(CardText.opener(card, name: "Mom", pronoun: .she, obstacle: .awkward, isFirst: false).hasPrefix("This app") == false)
    }
}
