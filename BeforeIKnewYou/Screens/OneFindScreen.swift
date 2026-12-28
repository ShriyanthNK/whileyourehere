import SwiftUI

struct OneFindScreen: View {
    let findID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let find = model.state.find(findID), let person = model.state.person(find.personID),
           let item = model.displays(for: person.id).first(where: { $0.id == findID }) {
            let world = person.world
            Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
                HStack {
                    CircleButton(kind: .back, label: "Back", color: world.strong) { model.closeOverlay() }
                    Spacer()
                    Button { model.overlay = .editFind(findID) } label: {
                        Text("Edit").font(.body(16, heavy: true)).padding(.horizontal, 20)
                            .frame(minHeight: 46).foregroundStyle(world.strong).background(.white, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Edit")
                }
                FindMotif(item: item, world: world, number: model.turn(of: find))
                VStack(alignment: .leading, spacing: 0) {
                    Art(name: item.icon, width: 150, height: 129)
                    Heading(text: item.title, size: 34, world: world).padding(.top, 20)
                    if !find.details.isEmpty {
                        BodyText(text: find.details, size: 18).padding(.top, 10)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(world.strong)
                .padding(.horizontal, 24).padding(.top, 26).padding(.bottom, 28)
                .background(world == .fridge ? item.color : FindMotif.paper(world, number: model.turn(of: find)))
                .overlay(alignment: .topTrailing) { if find.level == .deep { DeepMagnet().padding(14) } }
                .background { Rectangle().fill(Color(hex: 0x17484A, opacity: 0.2)).offset(y: 8) }
                .rotationEffect(.degrees(-1.5))
                .padding(.top, 26)
                if let photo = find.photoFile { FindPhoto(file: photo).padding(.top, 24) }
                if let clip = find.audioFile {
                    VoicePlayer(file: clip, seconds: find.audioSeconds).padding(.top, find.photoFile == nil ? 28 : 14)
                }
                if let card = model.game.dealer.card(find.cardID) {
                    VStack(alignment: .leading, spacing: 3) {
                        BodyText(text: "The card, \(find.deck.title(for: person))")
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

/// What a place puts above an opened find, so it still looks like it came from there.
struct FindMotif: View {
    let item: FindDisplay
    let world: World
    let number: Int

    /// The sheet the words are written on.
    static func paper(_ world: World, number: Int) -> Color {
        let turn = (number - 1) % 3
        return switch world.theme.find {
        case .album: [Color(hex: 0xFFD3E2), Color(hex: 0xC9F2E6), Color(hex: 0xFFE9A8)][turn]
        case .poster: [Color(hex: 0xFFE27A), Color(hex: 0xBFE9FF), Color(hex: 0xD9CCFF)][turn]
        case .ticket: turn == 1 ? Color(hex: 0xFFF6C9) : .white
        default: .white
        }
    }

    var body: some View {
        let turn = (number - 1) % 3
        Group {
            switch world.theme.find {
            case .flower: Art(name: ["flower-sunflower", "flower-tulip", "flower-daisy"][turn], width: 74, height: 110)
            case .shirt: Art(name: ["shirt-cream", "shirt-pink", "shirt-blue"][turn], width: 82, height: 100)
            case .lantern: Art(name: ["lantern-red", "lantern-green", "lantern-blue"][turn], width: 68, height: 104)
            case .album: Vinyl().frame(width: 96, height: 96)
            case .ticket: Text("No. \(number)").font(.head(24, world))
            case .note, .tool, .poster: EmptyView()
            }
        }
        .padding(.top, 14)
        .padding(.bottom, -14)
        .accessibilityHidden(true)
    }
}
