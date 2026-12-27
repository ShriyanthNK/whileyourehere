import SwiftUI

/// Edit someone, or add someone new.
struct EditPersonScreen: View {
    let personID: UUID?
    @Environment(AppModel.self) private var model
    @State private var kind = PersonKind.other
    @State private var name = ""
    @State private var world = World.fridge
    @State private var pronoun = Pronoun.they
    @State private var confirmingRemove = false
    @State private var loaded = false

    private var person: Person? { model.state.person(personID) }

    /// Mom and Dad can each be added once.
    private var kinds: [PersonKind] {
        let taken = Set(model.state.activePeople.map(\.kind))
        return [.mom, .dad].filter { !taken.contains($0) } + [.other]
    }

    var body: some View {
        let object = pronoun.object
        // The screen wears the current person's place, not the one being picked below.
        let theme = model.currentPerson?.world ?? .fridge
        Page(background: theme.background, ink: theme.ink, pegboard: theme == .garage) {
            HStack {
                CircleButton(kind: .back, label: "Back") { model.closeOverlay() }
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
            NameField(label: "What do you call \(object)?", prompt: "Their name", text: $name)
                .padding(.top, person == nil ? 20 : 30)
            BodyText(text: "Mama, Amma, Linda. Whatever you actually say.").padding(.top, 8)
            if kind == .other {
                PronounPicker(pronoun: $pronoun).padding(.top, 16)
            }
            Heading(text: "Pick a place for \(pronoun.possessive) finds", size: 22, world: theme).padding(.top, 26)
            PlacePicker(world: $world).padding(.top, 12)
            BodyText(text: "Any place works for anyone.").padding(.top, 14)
            Spacer(minLength: 16)
        } footer: {
            BigButton(title: "Save", fill: theme.ink, height: 62) { save() }
                .disabled(name.trimmed.isEmpty)
                .opacity(name.trimmed.isEmpty ? 0.4 : 1)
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

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let person {
            kind = person.kind
            name = person.name
            world = person.world
            pronoun = person.pronoun
        } else {
            choose(kinds.first ?? .other)
        }
    }

    private func choose(_ value: PersonKind) {
        kind = value
        name = value == .mom ? "Mom" : value == .dad ? "Dad" : ""
        world = value == .dad ? .garage : .fridge
        pronoun = value == .mom ? .she : value == .dad ? .he : .they
    }

    private func save() {
        if let personID {
            model.change { $0.updatePerson(personID, name: name, world: world, pronoun: pronoun) }
        } else {
            let id = model.change { $0.addPerson(kind: kind, name: name.trimmed, world: world, pronoun: pronoun) }
            model.show(id)
            model.tab = .home
        }
        model.closeOverlay()
    }
}
