import SwiftUI

/// The find drops onto the fridge or wall, then the new dot fills.
struct ItsUpScreen: View {
    let findID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stuck = false
    @State private var popped = false
    @State private var burst = false
    @State private var message: String?
    @State private var sent = false
    @State private var drop: Task<Void, Never>?
    @Environment(\.shortScreen) private var short

    var body: some View {
        if let find = model.state.find(findID), let person = model.state.person(find.personID),
           let item = model.displays(for: person.id).first(where: { $0.id == findID }) {
            content(find: find, person: person, item: item)
                .texting($message) { sent = true }
                .onAppear { play(quiet: find.isBlank) }
                .onDisappear { drop?.cancel() }
        }
    }

    private func play(quiet: Bool) {
        // Skipping is quiet: no drop, no confetti.
        if quiet || reduceMotion {
            stuck = true
            popped = true
            return
        }
        drop = Task {
            try? await Task.sleep(for: .seconds(0.1))
            withAnimation(.spring(duration: 0.45, bounce: 0.35)) { stuck = true }
            try? await Task.sleep(for: .seconds(0.3))
            guard !Task.isCancelled else { return }
            Haptics.soft()
            burst = true
            try? await Task.sleep(for: .seconds(0.3))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.35, bounce: 0.45)) { popped = true }
            Haptics.success()
        }
    }

    private func finish() {
        guard !popped else { return }
        drop?.cancel()
        stuck = true
        popped = true
    }

    private func content(find: Find, person: Person, item: FindDisplay) -> some View {
        let world = person.world
        // A season that already rolled over is counted from what's on the wall.
        let done = find.season == person.season ? person.finishedThisSeason
            : model.state.finds.count { $0.personID == person.id && $0.season == find.season }
        let length = model.game.dealer.seasonLength(person, model.state)
        // A finished season that already rolled over still shows as finished here.
        let total = find.season == person.season ? length : done
        let left = max(0, total - done)
        let progress = left == 0 ? "Season \(find.season) is done."
            : left == 1 ? "One more finishes Season \(find.season)."
            : "\(done) of \(total). \(CardText.counted(left).capitalized) more finish Season \(find.season)."
        let count = model.state.streak.count
        let pill = model.state.finds.count == 1 ? "First one’s up" : "\(count) in a row"
        let title = find.isBlank ? "It counts." : world.theme.landed

        return Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
            Heading(text: title, size: short ? 32 : 43, world: world, centered: true).padding(.top, short ? 0 : 18)
            StuckFind(person: person, item: item, number: model.turn(of: find), settled: popped)
                .modifier(Landing(style: world.theme.find, landed: stuck, settled: popped))
                .padding(.top, short ? 12 : 34)
            HStack(spacing: 12) {
                // Grins as the find lands; a skipped card gets a nod, because it still counts.
                SmileyFace(world: world, reaction: find.isBlank ? .nod : .grin, size: 48,
                           delay: find.isBlank ? 0.3 : 0.45)
                Pill(text: pill, fill: world.strong, ink: .white)
                    .scaleEffect(popped ? 1 : 0.7)
                    .opacity(popped ? 1 : 0)
            }
            .padding(.top, short ? 10 : 24)
            SeasonDots(season: find.season, done: done, total: total, size: total > 6 ? 20 : 26,
                       ink: world.theme.dotRing, emptyFill: world.theme.dotEmpty,
                       showNewest: popped)
                .padding(.top, short ? 10 : 20)
            BodyText(text: progress, size: 17, heavy: true, centered: true).padding(.top, 9)
            Spacer(minLength: 16)
        } footer: {
            if !find.isBlank {
                VStack(alignment: .leading, spacing: 3) {
                    BodyText(text: "Text \(person.name) after")
                    BodyText(text: "“\(CardText.thanks)”", size: 18, heavy: true)
                }
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 18).padding(.vertical, 14)
                .background(.white, in: .rect(cornerRadius: 24))
                .padding(.bottom, 12)
                .accessibilityElement(children: .combine)
            }
            // Sending is the next step until it's done; then leaving is.
            if find.isBlank || sent {
                BigButton(title: "Done", fill: world.button, text: world.onButton, height: 60, ring: world.theme.buttonRing) {
                    model.doneWithFind(findID)
                }
            } else {
                BigButton(title: "Send it", fill: world.button, text: world.onButton, height: 60, ring: world.theme.buttonRing) {
                    message = CardText.thanks
                }
                LinkButton(title: "Done", color: world.ink) { model.doneWithFind(findID) }.padding(.top, 4)
            }
        }
        .simultaneousGesture(TapGesture().onEnded(finish))
        .overlay { if burst && !reduceMotion { Confetti() } }
    }
}

struct StuckFind: View {
    let person: Person
    let item: FindDisplay
    var number = 1
    var settled = true
    @Environment(\.shortScreen) private var short

    var body: some View {
        switch person.world.theme.find {
        case .note: note.frame(width: 270)
        case .tool: WallTool(item: item, artHeight: short ? 110 : 180, showCaption: true).frame(width: 270)
        default:
            PlaceFind(item: item, world: person.world, number: number, showCaption: true, scale: 1, settled: settled)
                .frame(width: person.world.theme.find == .album ? 236 : 190)
        }
    }

    private var note: some View {
        VStack(alignment: .leading, spacing: short ? 6 : 12) {
            Art(name: item.icon, width: short ? 76 : 120, height: short ? 60 : 94)
            Spacer(minLength: 0)
            Heading(text: item.title, size: short ? 22 : 26, isHeader: false)
            Text("\(person.name), \(item.find.day.short)").font(.body())
        }
        .foregroundStyle(Color.ink)
        .padding(short ? 14 : 22)
        .frame(maxWidth: .infinity, minHeight: short ? 210 : 250, alignment: .leading)
        .frame(maxHeight: short ? 224 : 286)
        .background(item.find.isBlank ? .white : item.color)
        .overlay(alignment: .topTrailing) { if item.find.level == .deep { DeepMagnet().padding(14) } }
        .background { Rectangle().fill(Color(hex: 0x17484A, opacity: 0.2)).offset(y: 8) }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .combine)
    }
}

/// One burst, then gone.
struct Confetti: View {
    private struct Piece: Identifiable {
        let id: Int
        let x, y, angle: Double
        let width: CGFloat
        let color: Color
    }

    private let pieces: [Piece] = {
        var random = SeededGenerator(seed: 7)
        let colors: [Color] = [.yellow, .blue, .purple, .white, .pink]
        return (0..<60).map { i in
            Piece(id: i, x: .random(in: 0.03...0.97, using: &random), y: .random(in: 0.14...0.48, using: &random),
                  angle: .random(in: 0...90, using: &random), width: i % 2 == 0 ? 14 : 9,
                  color: colors[i % colors.count])
        }
    }()

    @State private var fallen = false
    @State private var gone = false

    var body: some View {
        GeometryReader { space in
            ForEach(pieces) { piece in
                RoundedRectangle(cornerRadius: 3).fill(piece.color)
                    .frame(width: piece.width, height: 14)
                    .rotationEffect(.degrees(piece.angle))
                    .position(x: piece.x * space.size.width,
                              y: piece.y * space.size.height + (fallen ? 0 : -120) + (gone ? 80 : 0))
                    .opacity(gone || !fallen ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .ignoresSafeArea()
        .task {
            withAnimation(.easeOut(duration: 0.55)) { fallen = true }
            try? await Task.sleep(for: .seconds(0.9))
            withAnimation(.easeIn(duration: 0.3)) { gone = true }
        }
    }
}
