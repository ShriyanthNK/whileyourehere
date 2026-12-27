import SwiftUI

/// Edit someone, or add someone new.
struct EditPersonScreen: View {
    let personID: UUID?
    @Environment(AppModel.self) private var model
    @State private var kind = PersonKind.other
    @State private var name = ""
    @State private var world = World.fridge
    @State private var pronoun = Pronoun.they
    @State private var skipLove = false
    @State private var relation: Relation?
    @State private var confirmingRemove = false
    @State private var loaded = false
    @State private var picking = false

    private var person: Person? { model.state.person(personID) }

    /// Mom and Dad can each be added once.
    private var kinds: [PersonKind] {
        let taken = Set(model.state.activePeople.map(\.kind))
        return [.mom, .dad].filter { !taken.contains($0) } + [.other]
    }

    var body: some View {
        if picking {
            PlacePickerScreen(name: name.trimmed, current: world, back: { model.turnWithin(forward: false); picking = false }, pick: placePicked)
        } else {
            form
        }
    }

    private var form: some View {
        // The screen wears the current person's place, not the one being picked below.
        let theme = model.currentPerson?.world ?? .fridge
        return Page(background: theme.background, ink: theme.ink, scenery: theme.theme.scenery) {
            HStack {
                CircleButton(kind: .back, label: "Back", color: theme.strong) { model.closeOverlay() }
                Spacer()
                Heading(text: person.map { "Edit \($0.name)" } ?? "Add someone", size: 28, world: theme, centered: true)
                Spacer()
                // Kept small and far from Save, so it isn't hit by accident.
                if let person, !person.removed {
                    Button { confirmingRemove = true } label: {
                        Text("Remove").font(.body(15, heavy: true)).lineLimit(1).fixedSize()
                            .frame(minWidth: 46, minHeight: 46).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .accessibilityLabel("Remove \(person.name)")
                    .accessibilityIdentifier("Remove \(person.name)")
                } else {
                    Color.clear.frame(width: 46, height: 46)
                }
            }
            if person == nil, kinds.count > 1 {
                HStack(spacing: 9) {
                    ForEach(kinds, id: \.self) { value in
                        ChoiceChip(title: value == .mom ? "Mom" : value == .dad ? "Dad" : "Someone else",
                                   selected: kind == value) { choose(value) }
                    }
                }
                .padding(.top, 24)
            }
            NameField(label: "What do you call them?", prompt: "Their name", text: $name)
                .padding(.top, person == nil ? 20 : 30)
            BodyText(text: "Mama, Amma, Linda. Whatever you actually say.").padding(.top, 8)
            if kind == .other {
                RelationPicker(relation: $relation).padding(.top, 16)
            }
            if person != nil {
                Button { model.turnWithin(forward: true); picking = true } label: {
                    HStack(spacing: 12) {
                        Art(name: world.theme.art, width: 56, height: 40)
                            .padding(6).background(world.theme.pickerFill, in: .rect(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Their place").font(.body())
                            Text("The \(world.placeName)").font(.body(19, heavy: true))
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.headline.weight(.black))
                    }
                    .foregroundStyle(Color.ink)
                    .padding(12)
                    .background(.white, in: .rect(cornerRadius: 20))
                    .contentShape(.rect(cornerRadius: 20))
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("place row")
                .padding(.top, 24)
            }
            SwitchRow(title: "Skip love story cards", isOn: $skipLove)
                .background(.white, in: .rect(cornerRadius: 20))
                .padding(.top, person == nil || kind == .other ? 16 : 12)
            BodyText(text: "No cards about dating or marriage.").padding(.top, 8)
            Spacer(minLength: 16)
        } footer: {
            BigButton(title: person == nil ? "Next" : "Save", fill: theme.theme.primary, text: theme.theme.onPrimary,
                      height: 62) { person == nil ? next() : save() }
                .disabled(unfinished)
                .opacity(unfinished ? 0.4 : 1)
        }
        .environment(\.world, theme)
        .sheet(isPresented: $confirmingRemove) {
            ChoiceSheet(title: "Remove \(person?.name ?? "")?", message: "Everything you saved stays.", world: theme,
                        choices: [.init(title: "Remove \(person?.name ?? "")", fill: .red) {
                            if let personID { model.change { $0.removePerson(personID) } }
                            model.closeOverlay()
                        }])
        }
        .onAppear(perform: load)
    }

    private var unfinished: Bool { name.trimmed.isEmpty || (kind == .other && relation == nil) }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let person {
            kind = person.kind
            name = person.name
            world = person.world
            pronoun = person.pronoun
            skipLove = person.skipLove == true
            relation = person.kind == .other ? World.relation(of: person) : nil
        } else {
            choose(kinds.first ?? .other)
        }
    }

    private func choose(_ value: PersonKind) {
        kind = value
        name = value == .mom ? "Mom" : value == .dad ? "Dad" : ""
        pronoun = value == .mom ? .she : value == .dad ? .he : .they
    }

    /// Adding: their place comes next, with one already chosen.
    private func next() {
        world = model.game.startingPlace(kind: kind, name: name.trimmed)
        model.turnWithin(forward: true)
        picking = true
    }

    private func placePicked(_ place: World) {
        world = place
        if personID != nil { model.turnWithin(forward: false) }
        picking = false
        // Changing it for someone takes effect right away.
        if let personID {
            model.change { $0.setPlace(personID, place) }
        } else {
            let id = model.change { $0.addPerson(kind: kind, name: name.trimmed, world: place, pronoun: pronoun) }
            if skipLove { model.change { $0.setSkipLove(id, true) } }
            if kind == .other, let relation { model.change { $0.setRelation(id, relation) } }
            model.show(id)
            model.tab = .home
            model.closeOverlay()
        }
    }

    private func save() {
        if let personID {
            model.change {
                $0.updatePerson(personID, name: name, world: world, pronoun: pronoun)
                $0.setSkipLove(personID, skipLove)
                if kind == .other, let relation { $0.setRelation(personID, relation) }
            }
        }
        model.closeOverlay()
    }
}
