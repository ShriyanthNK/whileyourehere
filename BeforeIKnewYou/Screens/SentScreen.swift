import SwiftUI

/// The app never reads replies, so this only holds the place.
struct SentScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        if let open = model.openCard, let person = model.state.person(open.personID),
           let card = model.game.dealer.card(open.cardID) {
            let world = person.world
            let they = person.pronoun
            Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
                HStack {
                    CircleButton(kind: .back, label: "Back", color: world.strong) { model.go(.mission) }
                    Spacer()
                    SmileyFace(world: world, reaction: .glance)
                }
                Heading(text: "Sent. Now we wait.", size: 44, world: world).padding(.top, 30)
                Text(CardText.opener(card, name: person.name, pronoun: they,
                                     obstacle: model.state.obstacle, isFirst: open.isFirst))
                    .font(.body(20, heavy: true))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22).padding(.vertical, 18)
                    .background(world.strong, in: UnevenRoundedRectangle(
                        topLeadingRadius: 28, bottomLeadingRadius: 28, bottomTrailingRadius: 6, topTrailingRadius: 28))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.leading, 44)
                    .padding(.top, 40)
                    .offset(y: shown || reduceMotion ? 0 : 14)
                    .opacity(shown ? 1 : 0)
                HStack(alignment: .bottom, spacing: 12) {
                    Text(person.name.prefix(1).uppercased())
                        .font(.head(23, world))
                        .frame(width: 48, height: 48)
                        .foregroundStyle(world.strong)
                        .background(world == .garage ? Color.white : world.theme.avatar, in: .circle)
                        .accessibilityHidden(true)
                    Text("\(they.possessive.capitalized) answer goes here")
                        .font(.body(16, heavy: true))
                        .padding(.horizontal, 22).padding(.vertical, 17)
                        .overlay {
                            UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 6,
                                                   bottomTrailingRadius: 28, topTrailingRadius: 28)
                                .strokeBorder(world.theme.slot,
                                              style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                        }
                    Spacer(minLength: 0)
                }
                .padding(.top, 18)
                Spacer(minLength: 16)
            } footer: {
                BodyText(text: "No answer by tomorrow? Just ask on your next call.", centered: true)
                    .padding(.bottom, 16)
                BigButton(title: "\(they.subject.capitalized) answered!", fill: world.button, text: world.onButton, ring: world.theme.buttonRing) {
                    model.weTalked()
                }
                LinkButton(title: "I’ll come back", color: world.ink) { model.go(.tabs) }.padding(.top, 4)
            }
            .onAppear { withAnimation(.easeOut(duration: 0.24)) { shown = true } }
        }
    }
}
