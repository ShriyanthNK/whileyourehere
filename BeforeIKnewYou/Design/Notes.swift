import SwiftUI

/// What a find needs to be drawn, so screens don't each work it out.
struct FindDisplay: Identifiable {
    let find: Find
    let icon: String
    let color: Color
    var id: UUID { find.id }

    var title: String { find.title.isEmpty ? "We talked" : find.title }
    var caption: String {
        let kind = find.audioFile != nil ? "Voice clip, " : find.photoFile != nil ? "Photo, " : ""
        return kind + find.day.short
    }
    var spoken: String {
        let deep = find.level == .deep ? ", Deep card" : ""
        return find.isBlank ? "Blank note from \(find.day.short). Tap to fill it in\(deep)"
            : "\(title), \(caption)\(deep)"
    }
}

extension AppModel {
    /// Which of this person's finds it was, from 1.
    func turn(of find: Find) -> Int {
        (state.finds.filter { $0.personID == find.personID }.firstIndex { $0.id == find.id } ?? 0) + 1
    }

    /// A person's finds, newest first. Each keeps its colour.
    func displays(for person: UUID) -> [FindDisplay] {
        let mine = state.finds.filter { $0.personID == person }
        return mine.enumerated().reversed().map { i, find in
            FindDisplay(find: find, icon: game.dealer.card(find.cardID)?.icon ?? "heart",
                        color: Color.noteColors[(i + 1) % Color.noteColors.count])
        }
    }
}

/// A tilted paper note on the fridge.
struct PaperNote: View {
    let item: FindDisplay
    var height: CGFloat = 112
    var tilt: Double = 0
    var showCaption = false

    private var room: CGFloat { item.find.isBlank ? max(height, 98) : height }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if item.find.isBlank {
                Text("We talked\n\(item.find.day.short)")
                Spacer(minLength: 4)
                Rectangle().fill(Color(hex: 0xC9D6D6)).frame(height: 3)
                Spacer(minLength: 4)
                Text("Tap to fill it in").font(.body(15, heavy: true))
            } else {
                // The drawing gives up room before the words do.
                if let photo = FindThumbnail.image(item.find.photoFile) {
                    FindSnapshot(image: photo)
                        .frame(maxWidth: 84, minHeight: 18, maxHeight: height < 140 ? 44 : 70, alignment: .leading)
                } else {
                    Image(item.icon).resizable().scaledToFit()
                        .frame(maxWidth: 50, minHeight: 18, maxHeight: 43, alignment: .leading)
                }
                Spacer(minLength: 2)
                Text(CardText.balanced(item.title)).lineLimit(showCaption ? 3 : 2).layoutPriority(1)
                if showCaption {
                    Text(item.caption).font(.body(15)).padding(.top, 3)
                }
            }
        }
        .font(.body(16, heavy: true))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, height < 105 ? 8 : 11)
        // A blank note has three lines of its own to fit.
        .frame(maxWidth: .infinity, minHeight: room, maxHeight: room, alignment: .leading)
        .background(item.find.isBlank ? .white : item.color)
        .overlay(alignment: .topTrailing) { if item.find.level == .deep { DeepMagnet().padding(8) } }
        .background { Rectangle().fill(Color(hex: 0x17484A, opacity: 0.18)).offset(y: 4) }
        .rotationEffect(.degrees(tilt))
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken)
    }
}

/// A tool hung on the garage wall with a white label.
struct WallTool: View {
    let item: FindDisplay
    var artHeight: CGFloat = 112
    var showCaption = false

    var body: some View {
        VStack(spacing: 8) {
            FindArt(item: item, width: artHeight * 0.56, height: artHeight)
            VStack(spacing: 3) {
                Text(CardText.balanced(item.title)).lineLimit(3)
                if showCaption || item.find.isBlank {
                    Text(item.find.isBlank ? item.find.day.short : item.caption).font(.body(15))
                }
            }
            .font(.body(16, heavy: true))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.brown)
            .padding(.horizontal, 6)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(.white, in: .rect(cornerRadius: 10))
            .overlay(alignment: .topTrailing) { if item.find.level == .deep { DeepMagnet().offset(x: 6, y: -8) } }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken)
    }
}

/// Deep cards leave a special find: it gets its own magnet.
struct DeepMagnet: View {
    var body: some View {
        Circle().fill(Color.purple)
            .overlay { Image(systemName: "star.fill").font(.system(size: 9, weight: .black)).foregroundStyle(.white) }
            .frame(width: 18, height: 18)
    }
}

struct EmptySlot: View {
    let text: String
    var height: CGFloat = 112

    var body: some View {
        Text(text)
            .font(.body(16, heavy: true))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: height)
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.tealLine, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
