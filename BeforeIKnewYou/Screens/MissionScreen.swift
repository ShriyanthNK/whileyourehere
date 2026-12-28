import SwiftUI

struct MissionScreen: View {
    @Environment(AppModel.self) private var model
    @State private var message: String?
    @Environment(\.shortScreen) private var short

    var body: some View {
        if let open = model.openCard, let person = model.state.person(open.personID),
           let card = model.game.dealer.card(open.cardID) {
            content(open: open, person: person, card: card)
                .texting($message) {
                    guard sendingOpener else { return }
                    model.change { $0.markTexted(person.id) }
                    model.go(.sent)
                    model.offerFirstPaywall(for: person.id)
                }
        }
    }

    @State private var sendingOpener = true

    private func content(open: OpenCard, person: Person, card: Card) -> some View {
        let world = person.world
        let obstacle = model.state.obstacle
        let opener = CardText.opener(card, name: person.name, pronoun: person.pronoun,
                                     obstacle: obstacle, isFirst: open.isFirst)
        let talkDay = model.state.schedule.talkDay.map { LocalDay.weekdayNames[$0 - 1] } ?? "next"
        let warmUp = CardText.fill(card.warmUp, name: person.name, pronoun: person.pronoun, day: talkDay)
        let followUp = CardText.fill(card.followUp, name: person.name, pronoun: person.pronoun)

        return Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
            HStack {
                CircleButton(kind: .close, label: "Back to home", color: world.strong) { model.go(.tabs) }
                Spacer()
                if open.missed == true { Pill(text: "Still got this one", ink: world.strong) }
            }
            // The warm-up box takes the drawing's place on the smallest phones.
            MissionCard(person: person, card: card, showArt: !(short && open.isFirst && obstacle == .distant))
                // The card turns over to meet you.
                .popIn(0.05, from: .deal)
                .padding(.top, short ? 8 : 18)

            if open.isFirst && obstacle == .distant {
                VStack(alignment: .leading, spacing: 8) {
                    BodyText(text: "Send a warm-up first")
                    BodyText(text: "“\(warmUp)”", size: short ? 16 : 17, heavy: true)
                    QuietButton(title: "Text the warm-up") {
                        sendingOpener = false
                        message = warmUp
                    }
                }
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 20).padding(.vertical, short ? 10 : 16)
                .background(.white, in: .rect(cornerRadius: 24))
                .padding(.top, short ? 8 : 14)
            }

            VStack(alignment: .leading, spacing: 5) {
                BodyText(text: "Say this")
                BodyText(text: "“\(opener)”", size: short ? 17 : 19, heavy: true)
                if open.isFirst && obstacle == .unsure {
                    BodyText(text: "Then ask").padding(.top, 8)
                    BodyText(text: "“\(followUp)”", size: 19, heavy: true)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20).padding(.vertical, short ? 10 : 16)
            .background(world.strong, in: .rect(cornerRadius: 24))
            .padding(.top, short ? 8 : 14)
            .accessibilityElement(children: .combine)
            .popIn(0.2)

            HStack(spacing: 11) {
                QuietButton(title: "Text \(person.name)\(open.texted == true ? " again" : "")", color: world.ink, fill: world == .garage ? .white : .clear) {
                    sendingOpener = true
                    message = opener
                }
                QuietButton(title: "It’s awkward", color: world.ink, fill: world == .garage ? .white : .clear) {
                    model.sheet = .help
                }
            }
            .padding(.top, short ? 8 : 12)
            .popIn(0.28)
            if open.isFirst && model.firstPaywallWaiting {
                LinkButton(title: "I’ll ask in person or later", color: world.ink) {
                    model.go(.tabs)
                    model.offerFirstPaywall(for: person.id)
                }
                .padding(.top, short ? 0 : 6)
            } else if open.missed != true {
                BodyText(text: "No rush. It stays open until you’ve talked.", centered: true).padding(.top, short ? 6 : 12)
            }
            Spacer(minLength: short ? 0 : 14)
        } footer: {
            BigButton(title: "We talked", fill: world.button, text: world.onButton, height: short ? 56 : 66, size: 22, ring: world.theme.buttonRing) {
                model.weTalked()
            }
        }
    }
}

struct MissionCard: View {
    let person: Person
    let card: Card
    var showArt = true
    @Environment(\.shortScreen) private var short

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack { deckTag; Spacer(); levelTag }
                VStack { deckTag; levelTag }
            }
            if showArt {
                Art(name: card.icon, width: short ? 100 : 154, height: short ? 78 : 120).frame(height: short ? 86 : 142)
            }
            Heading(text: CardText.fill(card.mission, name: person.name, pronoun: person.pronoun),
                    size: short ? 23 : 28, world: person.world, centered: true)
        }
        .foregroundStyle(person.world.strong)
        .padding(.horizontal, 20).padding(.top, short ? 12 : 20).padding(.bottom, short ? 14 : 26)
        .background(.white, in: .rect(cornerRadius: 30))
    }

    private var deckTag: some View { Tag(text: card.deck.title(for: person), fill: card.deck.color(in: .fridge)) }
    private var levelTag: some View { Tag(text: card.level.title, fill: Color(hex: 0xECE7DC)) }
}

/// "It's awkward": help lines and the redraw.
struct HelpSheet: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(AppModel.self) private var model

    var body: some View {
        BottomSheet(close: close) {
            if let open = model.openCard, let person = model.state.person(open.personID),
               let card = model.game.dealer.card(open.cardID) {
                lines(person: person, card: card)
            }
        }
    }

    /// The tip is for the first visit only.
    private func close() {
        if !model.state.seenRedrawTip { model.change { $0.state.seenRedrawTip = true } }
        model.sheet = nil
    }

    @ViewBuilder private func lines(person: Person, card: Card) -> some View {
        let they = person.pronoun
        let day = model.state.schedule.talkDay.map { LocalDay.weekdayNames[$0 - 1] } ?? "next"
        HStack {
            // At the biggest text sizes the title needs the whole width.
            if !typeSize.isAccessibilitySize {
                SmileyFace(world: person.world, reaction: .calm, size: 46)
                    .background(person.world.cardBack, in: .circle.inset(by: -4))
            }
            Heading(text: "If it gets weird", size: 29, world: person.world)
            CircleButton(kind: .close, label: "Close", fill: Color(hex: 0xE4F4F1)) { close() }
        }
        HelpLine(title: "Warm \(person.name) up first",
                 line: "“\(CardText.fill(card.warmUp, name: person.name, pronoun: they, day: day))”",
                 color: Color(hex: 0xFFF0B8))
        HelpLine(title: "\(person.name) asks why you’re asking",
                 line: World.relation(of: person) == .parent || World.relation(of: person) == .elder
                     ? "“I realized I don’t really know much about you before me.”"
                     : "“I realized there’s a lot about you I don’t know.”", color: Color(hex: 0xFFD9E6))
        HelpLine(title: "You get a one-word answer", line: "“What happened after that?”", color: Color(hex: 0xD8E8FF))
        HelpLine(title: "It gets heavy", line: "“You don’t have to get into it.” Stopping still counts as done.",
                 color: .paleTeal)
        if !model.state.seenRedrawTip, !model.plan.entitled {
            BodyText(text: "One redraw a month, shared by everyone.", heavy: true, centered: true).padding(.top, 8)
        }
        BodyText(text: model.plan.entitled ? "Rather have a different card?" : "Does this one hit something painful?",
                 centered: true).padding(.top, 8)
        if model.game.canRedraw(person.id, entitled: model.plan.entitled) {
            BigButton(title: model.plan.entitled ? "Redraw it" : "Redraw it, 1 left this month", height: 58) {
                close()
                model.redraw()
            }
        } else {
            BodyText(text: !model.plan.entitled && model.game.redrawsLeft == 0 ? "Your redraw comes back next month."
                     : "There’s no other card to swap in.", heavy: true, centered: true)
                .frame(minHeight: 58)
        }
    }
}

struct HelpLine: View {
    let title: String
    let line: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            BodyText(text: title)
            BodyText(text: line, size: 17, heavy: true)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(color, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}
