import SwiftUI

struct CollectionScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var filter: Deck?

    private var person: Person? {
        model.state.person(model.collectionPerson) ?? model.currentPerson ?? model.state.people.first
    }

    var body: some View {
        if let person {
            PersonSlide(person: person) { page($0) }
        } else {
            NobodyHome()
        }
    }

    @ViewBuilder private func page(_ person: Person) -> some View {
            let world = person.world
            let all = model.displays(for: person.id)
            let shown = all.filter { filter == nil || $0.find.deck == filter }
            VStack(spacing: 0) {
                HStack {
                    PersonPill(name: person.name, world: world) { model.sheet = .switcher }
                    Spacer()
                    Pill(text: all.count == 1 ? "1 find" : "\(all.count) finds", ink: world.strong)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                }
                .padding(.horizontal, 20).padding(.top, 12)
                FilterRow(world: world, backTitle: Deck.beforeYouExisted.title(for: person), filter: $filter).padding(.top, 18)
                ScrollView {
                    Group {
                        if shown.isEmpty {
                            EmptyCollection(world: world, filtered: !all.isEmpty) { filter = nil }
                        } else {
                            grid(shown, world: world)
                        }
                    }
                    .padding(.horizontal, world == .fridge ? 16 : 24)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
                    .background {
                        if world == .fridge { RoundedRectangle(cornerRadius: 24).fill(Color.paleTeal) }
                    }
                    .padding(.horizontal, world == .fridge ? 12 : 0)
                }
                .padding(.top, 16)
            }
            .foregroundStyle(world.ink)
            .font(.body())
            .background { PageBackground(color: world.background, scenery: world.theme.scenery) }
    }

    private func grid(_ items: [FindDisplay], world: World) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 20, alignment: .top),
                            count: typeSize.isAccessibilitySize ? 1 : 2)
        let tilts = [-2.0, 2, 1, -1.5, -1, 2]
        return LazyVGrid(columns: columns, spacing: world == .garage ? 10 : 18) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                Button {
                    model.overlay = item.find.isBlank ? .editFind(item.id) : .find(item.id)
                } label: {
                    if world == .fridge {
                        PaperNote(item: item, height: 170, tilt: tilts[i % 6], showCaption: true)
                    } else {
                        // Numbered by the order they went up, newest first on screen.
                        PlaceFind(item: item, world: world, number: model.turn(of: item.find), showCaption: true)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("find")
            }
        }
    }
}

struct FilterRow: View {
    let world: World
    let backTitle: String
    @Binding var filter: Deck?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip("All", nil)
                chip(Deck.dumbDecisions.title, .dumbDecisions)
                chip(Deck.loveStory.title, .loveStory)
                chip(backTitle, .beforeYouExisted)
                ForEach(Deck.allCases.dropFirst(3), id: \.self) { chip($0.title, $0) }
            }
            .padding(.horizontal, 20)
        }
        .scrollIndicators(.hidden)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func chip(_ title: String, _ deck: Deck?) -> some View {
        Button { filter = deck } label: {
            Text(title).font(.body(16, heavy: true))
                .foregroundStyle(filter == deck ? .white : world.strong)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(filter == deck ? world.strong : .white, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(filter == deck ? .isSelected : [])
        .accessibilityIdentifier("filter \(title)")
    }
}

struct EmptyCollection: View {
    let world: World
    let filtered: Bool
    let showAll: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            SmileyFace(world: world, size: 80)
            Heading(text: filtered ? "Nothing from this deck yet" : "Nothing up here yet", size: 24, world: world, centered: true)
            BodyText(text: filtered ? "Finds from other decks are still here."
                     : "What you find out goes here.", centered: true)
            if filtered {
                BigButton(title: "Show all", fill: world.theme.primary, text: world.theme.onPrimary, height: 56) { showAll() }.padding(.top, 8)
            }
        }
        .padding(.vertical, 40)
    }
}
