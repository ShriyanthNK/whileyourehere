import SwiftUI

/// Shows only the answers that changed something.
struct ReadyScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.shortScreen) private var short

    private struct Change: Identifiable {
        var id: String
        var effect: String
    }

    private var draft: SetupDraft { model.state.setup }

    private var lead: (name: String, world: World, pronoun: Pronoun) {
        switch draft.who ?? .mom {
        case .mom, .both: (draft.momName.trimmed.isEmpty ? "Mom" : draft.momName.trimmed, .fridge, .she)
        case .dad: (draft.dadName.trimmed.isEmpty ? "Dad" : draft.dadName.trimmed, .garage, .he)
        case .other: (draft.otherName.trimmed,
                      World.starting(kind: .other, name: draft.otherName.trimmed, used: []), draft.otherPronoun)
        }
    }

    private var changes: [Change] {
        var list: [Change] = []
        switch draft.obstacle {
        case .awkward: list.append(.init(id: Obstacle.awkward.title, effect: "Your first card is one text. No call needed."))
        case .unsure: list.append(.init(id: Obstacle.unsure.title, effect: "Your first card gives you the exact words."))
        case .busy: list.append(.init(id: Obstacle.busy.title, effect: "Your first card is one text \(lead.name) can answer whenever."))
        case .distant: list.append(.init(id: Obstacle.distant.title, effect: "Your first card is a light one, with a warm-up text first."))
        case .curious, nil: break
        }
        switch draft.living {
        case .no: list.append(.init(id: "We don’t live together", effect: "No cards that need you in the same room."))
        case .yes: list.append(.init(id: "We live together", effect: "Some cards can happen in the same room."))
        case .sometimes: list.append(.init(id: "We’re sometimes under one roof", effect: "Some cards can happen in the same room."))
        case nil: break
        }
        if let age = draft.age {
            let label = age == .older ? "I’m 30 or older" : "I’m \(age.title)"
            // A brother or a friend doesn't get the "at your age" cards.
            let older = draft.who != .other || draft.otherRelation == .parent || draft.otherRelation == .elder
            list.append(.init(id: label, effect: older ? "Cards about who \(lead.name) was at your age."
                                                  : "Cards that fit where you are in life."))
        }
        if draft.who == .both && draft.couple {
            list.append(.init(id: CoupleTitle.text(mom: draft.momName, dad: draft.dadName), effect: "Some cards ask about the two of them."))
        }
        return list
    }

    private func row(_ who: String, _ text: String, size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            BodyText(text: who, size: 14).frame(width: 62, alignment: .leading)
            BodyText(text: text, size: size, heavy: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    var body: some View {
        let lead = lead
        Page(background: lead.world.background, ink: lead.world.ink, scenery: lead.world.theme.scenery) {
            HStack {
                CircleButton(kind: .back, label: "Back") { model.change { $0.state.setup.step = .obstacle } }
                Spacer()
            }
            // On small phones every answer should show without scrolling.
            if !short || changes.count < 3 {
                Art(name: lead.world.theme.cardArt == nil ? lead.world.theme.art : lead.world.rawValue, width: 230, height: changes.count > 3 ? 90 : changes.count > 2 ? 112 : 170)
                    .popIn(0.15, rise: -40, tilt: -8)
            }
            Heading(text: "\(lead.name)’s \(lead.world.placeName) is ready", size: 38, world: lead.world, centered: true)
                .padding(.top, 14)
                .popIn(0.3)
            VStack(spacing: 9) {
                ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                    VStack(alignment: .leading, spacing: 0) {
                        row("You said", change.id, size: 16)
                            .foregroundStyle(lead.world.theme.onPrimary)
                            .background(lead.world.theme.primary)
                        row("So", change.effect, size: 18)
                            .foregroundStyle(Color.ink)
                            .background(.white)
                    }
                    .clipShape(.rect(cornerRadius: 22))
                    .accessibilityElement(children: .combine)
                    .popIn(0.65 + Double(index) * 0.14, from: .left)
                }
            }
            .padding(.top, 18)
            Spacer(minLength: 12)
        } footer: {
            BigButton(title: "Flip my first card", fill: lead.world.theme.primary, text: lead.world.theme.onPrimary) {
                model.change { $0.finishSetup() }
                if let person = model.currentPerson { model.startPick(person) }
            }
        }
    }
}
