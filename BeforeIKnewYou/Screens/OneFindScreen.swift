import SwiftUI

struct OneFindScreen: View {
    let findID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let find = model.state.find(findID), let person = model.state.person(find.personID),
           let item = model.displays(for: person.id).first(where: { $0.id == findID }) {
            let world = person.world
            Page(background: world.background, ink: world.ink, pegboard: world == .garage) {
                HStack {
                    CircleButton(kind: .back, label: "Back to collection", color: world.ink) { model.closeOverlay() }
                    Spacer()
                    Button { model.overlay = .editFind(findID) } label: {
                        Text("Edit").font(.body(16, heavy: true)).padding(.horizontal, 20)
                            .frame(minHeight: 46).background(.white, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Edit")
                }
                VStack(alignment: .leading, spacing: 0) {
                    Art(name: item.icon, width: 150, height: 129)
                    Heading(text: item.title, size: 34, world: world).padding(.top, 20)
                    if !find.details.isEmpty {
                        BodyText(text: find.details, size: 18).padding(.top, 10)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(world.ink)
                .padding(.horizontal, 24).padding(.top, 26).padding(.bottom, 28)
                .background(world == .fridge ? item.color : .white)
                .overlay(alignment: .topTrailing) { if find.level == .deep { DeepMagnet().padding(14) } }
                .background { Rectangle().fill(Color(hex: 0x17484A, opacity: 0.2)).offset(y: 8) }
                .rotationEffect(.degrees(-1.5))
                .padding(.top, 26)
                if let photo = find.photoFile { FindPhoto(file: photo).padding(.top, 28) }
                if let clip = find.audioFile {
                    VoicePlayer(file: clip, seconds: find.audioSeconds).padding(.top, find.photoFile == nil ? 28 : 14)
                }
                if let card = model.game.dealer.card(find.cardID) {
                    VStack(alignment: .leading, spacing: 3) {
                        BodyText(text: "The card, \(find.deck.title)")
                        BodyText(text: CardText.fill(card.mission, name: person.name, pronoun: person.pronoun),
                                 size: 18, heavy: true)
                    }
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(world == .fridge ? Color.paleTeal : .white, in: .rect(cornerRadius: 24))
                    .padding(.top, 14)
                    .accessibilityElement(children: .combine)
                }
                Spacer(minLength: 16)
            } footer: {
                BodyText(text: "\(person.name), \(find.day.short)", heavy: true, centered: true)
            }
        }
    }
}
