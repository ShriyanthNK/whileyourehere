import SwiftUI

/// The 1080 x 1920 picture, drawn at a third of that size. Words only where they were chosen.
struct SeasonPicture: View {
    let headline: String
    let items: [FindDisplay]
    /// The words to print, by note. A note not listed shows its picture only.
    let words: [UUID: String]
    var world = World.fridge

    var body: some View {
        VStack(spacing: 0) {
            Text(headline).font(.custom("Baloo2-ExtraBold", fixedSize: 34)).multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
            // A new place shows itself. The fridge and garage picture is as it was.
            if world.theme.cardArt == nil {
                Art(name: world.theme.art, width: 84, height: 60).padding(.top, 10)
            }
            Spacer(minLength: 16)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(132), spacing: 16), count: 2), spacing: 16) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                    VStack(spacing: 6) {
                        Image(item.icon).resizable().scaledToFit().frame(width: 64, height: words[item.id] == nil ? 66 : 42)
                        if let text = words[item.id] {
                            Text(text).font(.custom("Nunito-ExtraBold", fixedSize: 14))
                                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
                                .foregroundStyle(Color.ink)
                        }
                    }
                    .padding(10)
                    .frame(width: 132, height: 118)
                    .background(item.color)
                    .rotationEffect(.degrees([-3.0, 2, 2, -2][i % 4]))
                }
            }
            Spacer(minLength: 16)
            Text(AppInfo.name).font(.custom("Nunito-ExtraBold", fixedSize: 14)).foregroundStyle(.white.opacity(0.85))
        }
        // Stories cover the top and bottom edges, so nothing sits there.
        .padding(.vertical, 80)
        .padding(.horizontal, 30)
        .frame(width: 360, height: 640)
        .background(world.partyFill)
    }

    @MainActor func render() -> UIImage? {
        let renderer = ImageRenderer(content: environment(\.dynamicTypeSize, .large))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

/// Preview first, choose which notes show their words, then Apple's share sheet.
struct ShareSeasonSheet: View {
    let person: Person
    let items: [FindDisplay]
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var shown: Set<UUID> = []
    @State private var file: SharedFile?

    struct SharedFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    private func words(_ item: FindDisplay) -> String {
        SeasonShare.scrub(item.title, people: model.state.people)
    }

    private var picture: SeasonPicture {
        SeasonPicture(headline: SeasonShare.headline(count: items.count, kind: person.kind), items: items,
                      words: Dictionary(uniqueKeysWithValues: items
                        .filter { shown.contains($0.id) && SeasonShare.canShowWords($0.find) }
                        .map { ($0.id, words($0)) }), world: person.world)
    }

    var body: some View {
        Page(background: .teal) {
            HStack {
                CircleButton(kind: .close, label: "Close") { dismiss() }
                Spacer()
            }
            if let image = picture.render() {
                Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 340)
                    .clipShape(.rect(cornerRadius: 18))
                    .padding(.top, 8)
                    .accessibilityLabel("Preview. \(picture.headline). "
                        + (picture.words.isEmpty ? "Pictures only, no words."
                           : "Words shown: " + picture.words.values.sorted().joined(separator: ", ")))
            }
            BodyText(text: "Tap a note to show its words.", size: 17, heavy: true, centered: true).padding(.top, 14)
            VStack(spacing: 8) {
                ForEach(items) { item in
                    row(item)
                }
            }
            .padding(.top, 10)
        } footer: {
            BigButton(title: "Share it") {
                guard let data = picture.render()?.pngData() else { return }
                let url = URL.temporaryDirectory.appending(path: "season.png")
                if (try? data.write(to: url)) != nil { file = SharedFile(url: url) }
            }
        }
        .sheet(item: $file) { ShareSheet(items: [$0.url]) }
    }

    private func row(_ item: FindDisplay) -> some View {
        let allowed = SeasonShare.canShowWords(item.find)
        let on = shown.contains(item.id)
        return Button {
            if on { shown.remove(item.id) } else { shown.insert(item.id) }
        } label: {
            HStack(spacing: 12) {
                Art(name: item.icon, width: 34, height: 34)
                Text(item.title).font(.body(16, heavy: true)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Text(!allowed ? "Picture only" : on ? "Words" : "Hidden").font(.body(15, heavy: true))
            }
            .foregroundStyle(on ? .white : Color.ink)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(minHeight: 52)
            .background(on ? Color.ink : .white, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .disabled(!allowed)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityHint(allowed ? "Shows or hides these words in the picture" : "A Deep card never shows its words")
    }
}
