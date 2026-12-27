import SwiftUI

struct SwitchSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let collecting = model.tab == .collection
        let selected = (collecting ? model.collectionPerson : nil) ?? model.currentPerson?.id
        // Collection also lists removed people who left finds behind.
        let people = model.state.people.filter { person in
            !person.removed || (collecting && model.state.finds.contains { $0.personID == person.id })
        }
        BottomSheet(close: { model.sheet = nil }) {
            Heading(text: "Who are you playing with?", size: 28)
            ForEach(people) { person in
                Button {
                    model.sheet = nil
                    if collecting { model.collectionPerson = person.id }
                    if !person.removed { model.show(person.id) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(person.name).font(.head(24, person.world)).lineLimit(2)
                            Text(person.removed ? "Removed, finds kept"
                                 : "\(person.pronoun.possessive.capitalized) \(person.world.placeName)")
                        }
                        Spacer()
                        Circle().fill(.white)
                            .overlay { Circle().strokeBorder(person.world.strong, lineWidth: person.id == selected ? 9 : 3) }
                            .frame(width: 28, height: 28)
                    }
                    .foregroundStyle(person.world.ink)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 80)
                    .background(person.world.background, in: .rect(cornerRadius: 22))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(person.id == selected ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("person \(person.name)")
            }
            Button {
                model.sheet = nil
                model.overlay = .person(nil)
            } label: {
                Text("Add someone else").font(.body(18, heavy: true)).frame(maxWidth: .infinity, minHeight: 60)
                    .overlay {
                        RoundedRectangle(cornerRadius: 22)
                            .strokeBorder(Color.ink, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("Add someone else")
            BodyText(text: "You pick who, the app picks the card. Everyone has their own, and there’s one streak.")
                .padding(.top, 6)
        }
    }
}
