import SwiftUI

struct SeasonDoneScreen: View {
    let personID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.shortScreen) private var short
    @State private var landed = 0
    @State private var sharing = false

    var body: some View {
        if let person = model.state.person(personID) {
            content(person)
        }
    }

    private func content(_ person: Person) -> some View {
        let finds = model.displays(for: person.id).filter { $0.find.season == person.season }.reversed()
        let items = Array(finds)
        let number = items.count
        let left = model.game.dealer.remaining(person, model.state).count
        let next = min(Dealer.laterSeasonCards, left)
        let others = model.state.activePeople.filter { $0.id != person.id }
        let other = others.first
        let tilts = [-3.0, 2, 2, -2]

        return Page(background: person.world.partyFill, ink: .white) {
            if !short { SmileyFace(world: person.world, reaction: .wink, size: 48, delay: 0.5) }
            Heading(text: "Season \(person.season), done!", size: short ? 36 : 46, centered: true).padding(.top, short ? 0 : 6)
            BodyText(text: "\(CardText.counted(number).capitalized) \(number == 1 ? "thing" : "things") you never knew about \(person.name).",
                     size: 18, centered: true)
                .padding(.top, short ? 4 : 12)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 18), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: short ? 10 : 20) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                    Group {
                        if person.world == .fridge || person.world == .garage {
                            PaperNote(item: item, height: short ? 82 : items.count > 4 ? 100 : 128, tilt: tilts[i % 4])
                        } else {
                            PlaceFind(item: item, world: person.world, number: model.turn(of: item.find), scale: 0.55)
                        }
                    }
                        .offset(y: i < landed || reduceMotion ? 0 : -22)
                        .opacity(i < landed || reduceMotion ? 1 : 0)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, short ? 10 : 14)
            if !SeasonShare.included(items.map(\.find)).isEmpty {
                QuietButton(title: "Share it", color: .white) { sharing = true }
                    .frame(maxWidth: 200)
                    .padding(.top, 10)
            }
            Spacer(minLength: 0)
        } footer: {
            if next > 0 {
                BodyText(text: "\(next) card\(next == 1 ? "" : "s") next. Who’s it about?", size: short ? 18 : 22, heavy: true, centered: true)
                    .padding(.bottom, short ? 8 : 14)
                BigButton(title: "Keep going with \(person.name)", fill: person.world.turnFill, text: person.world.onTurnFill, height: short ? 52 : 62) {
                    model.leaveSeasonDone(personID, keepGoing: true)
                }
            } else {
                BodyText(text: "You’ve asked \(person.name) everything we’ve got.", size: 18, heavy: true, centered: true)
                    .padding(.bottom, 14)
                if other == nil {
                    BigButton(title: "Back home", fill: person.world.turnFill, text: person.world.onTurnFill, height: short ? 52 : 62) {
                        model.leaveSeasonDone(personID, keepGoing: false)
                    }
                }
            }
            if let other {
                // Only one button stands out: theirs, unless there's nothing left to keep going with.
                if next > 0 {
                    QuietButton(title: "\(other.name)’s turn", color: .white) {
                        model.leaveSeasonDone(personID, keepGoing: false, switchTo: other.id)
                    }
                    .padding(.top, 11)
                } else {
                    BigButton(title: "\(other.name)’s turn", fill: other.world.turnFill, text: other.world.onTurnFill, height: short ? 52 : 62) {
                        model.leaveSeasonDone(personID, keepGoing: false, switchTo: other.id)
                    }
                }
            }
            LinkButton(title: "Someone new", color: .white) {
                model.leaveSeasonDone(personID, keepGoing: false, addSomeone: true)
            }
            .padding(.top, 4)
        }
        .sheet(isPresented: $sharing) {
            ShareSeasonSheet(person: person, items: items.filter { !$0.find.isBlank })
        }
        .task {
            guard !reduceMotion, !items.isEmpty else { return }
            // All the finds land inside 0.7 seconds.
            let gap = 0.45 / Double(items.count)
            for i in 1...items.count {
                withAnimation(.spring(duration: 0.25, bounce: 0.3)) { landed = i }
                Haptics.light()
                try? await Task.sleep(for: .seconds(gap))
            }
        }
    }
}
