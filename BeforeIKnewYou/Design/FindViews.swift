import SwiftUI

/// One find, drawn the way its place draws them. `number` is its turn, from 1.
struct PlaceFind: View {
    let item: FindDisplay
    let world: World
    let number: Int
    var showCaption = false
    /// Shrinks the art on short screens. Words stay full size.
    var scale: CGFloat = 1
    /// True once the landing has settled, for the last beat: popping, taping, lighting.
    var settled = true

    private var turn: Int { (number - 1) % 3 }
    private var title: String { item.title }
    private var caption: String { item.find.isBlank ? item.find.day.short : item.caption }

    var body: some View {
        Group {
            switch world.theme.find {
            case .note: PaperNote(item: item, height: 170, showCaption: showCaption)
            case .tool: WallTool(item: item, artHeight: 104 * scale, showCaption: showCaption)
            case .flower: flower
            case .shirt: shirt
            case .album: album
            case .poster: poster
            case .lantern: lantern
            case .ticket: ticket
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken)
    }

    private var label: some View {
        VStack(spacing: 2) {
            Text(CardText.balanced(title)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
            if showCaption || item.find.isBlank { Text(caption).font(.body(14)) }
        }
        .font(.body(16, heavy: true))
        .multilineTextAlignment(.center)
        .foregroundStyle(Color(hex: 0x1B2440))
        .padding(.horizontal, 4).padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 54)
        .background(.white, in: .rect(cornerRadius: 10))
        .overlay(alignment: .topTrailing) { deep.offset(x: 6, y: -8) }
    }

    @ViewBuilder private var deep: some View { if item.find.level == .deep { DeepMagnet() } }

    private var flower: some View {
        VStack(spacing: 4) {
            Art(name: ["flower-sunflower", "flower-tulip", "flower-daisy"][turn], width: 100 * scale, height: 150 * scale)
            label
        }
    }

    private var shirt: some View {
        VStack(spacing: 8) {
            Art(name: ["shirt-cream", "shirt-pink", "shirt-blue"][turn], width: 100 * scale, height: 122 * scale)
                .overlay { FindArt(item: item, width: 44 * scale, height: 44 * scale).offset(y: 14 * scale) }
            label
        }
    }

    private var lantern: some View {
        VStack(spacing: 8) {
            Art(name: ["lantern-red", "lantern-green", "lantern-blue"][turn], width: 84 * scale, height: 128 * scale)
                .overlay { FindArt(item: item, width: 40 * scale, height: 40 * scale).offset(y: 11 * scale) }
                .shadow(color: Color(hex: 0xFFF0B8, opacity: settled ? 0.55 : 0), radius: 14)
                .saturation(settled ? 1 : 0.4)
            label
        }
    }

    private var album: some View {
        let cover = [Color(hex: 0xFFD3E2), Color(hex: 0xC9F2E6), Color(hex: 0xFFE9A8)][turn]
        return ZStack(alignment: .leading) {
            Vinyl()
                .frame(maxWidth: 104 * scale, maxHeight: 104 * scale)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .offset(x: settled ? 0 : -30)
            VStack(alignment: .leading, spacing: 4) {
                FindArt(item: item, width: 48 * scale, height: 48 * scale)
                Spacer(minLength: 0)
                Text(CardText.balanced(title)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                if showCaption || item.find.isBlank { Text(caption).font(.body(14)) }
            }
            .font(.body(15, heavy: true))
            .foregroundStyle(Color(hex: 0x1B2440))
            .padding(.horizontal, 10).padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 116 * max(scale, 0.9), alignment: .leading)
            .background(cover, in: .rect(cornerRadius: 6))
            .overlay(alignment: .topTrailing) { deep.padding(6) }
            // The record shows past the right edge of the sleeve.
            .padding(.trailing, 26)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var poster: some View {
        let paper = [Color(hex: 0xFFE27A), Color(hex: 0xBFE9FF), Color(hex: 0xD9CCFF)][turn]
        return VStack(spacing: 8) {
            FindArt(item: item, width: 92 * scale, height: 84 * scale).padding(.top, 24 * scale)
            Spacer(minLength: 0)
            VStack(spacing: 2) {
                Text(CardText.balanced(title)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                if showCaption || item.find.isBlank { Text(caption).font(.body(14)) }
            }
            .font(.head(17, .oldRoom))
            .multilineTextAlignment(.center)
            .padding(.bottom, 14)
        }
        .foregroundStyle(Color(hex: 0x4D0B26))
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: 240 * scale)
        .fixedSize(horizontal: false, vertical: true)
        .background(paper)
        .background { Rectangle().fill(Color(hex: 0x4D0B26, opacity: 0.18)).offset(y: 6) }
        .overlay(alignment: .top) {
            Rectangle().fill(.white.opacity(0.8)).frame(width: 46, height: 22)
                .offset(y: -10)
                .scaleEffect(settled ? 1 : 1.5)
                .opacity(settled ? 1 : 0)
        }
        .overlay(alignment: .topTrailing) { deep.padding(6) }
        .rotationEffect(.degrees([-2.0, 1.5, -1.5][turn]))
    }

    private var ticket: some View {
        VStack(spacing: 8) {
            Text("No. \(number)").font(.head(17, .diner))
            DashedLine().stroke(Color(hex: 0xD9A79A), style: StrokeStyle(lineWidth: 4, dash: [8, 5])).frame(height: 4)
            FindArt(item: item, width: 72 * scale, height: 64 * scale).padding(.vertical, 6 * scale)
            VStack(spacing: 2) {
                Text(CardText.balanced(title)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                if showCaption || item.find.isBlank { Text(caption).font(.body(14)) }
            }
            .font(.body(16, heavy: true))
            .multilineTextAlignment(.center)
        }
        .foregroundStyle(Color(hex: 0x5A0F0A))
        .padding(.horizontal, 8).padding(.top, 14).padding(.bottom, 26)
        .frame(maxWidth: .infinity)
        .background(turn == 1 ? Color(hex: 0xFFF6C9) : .white, in: TicketShape())
        .overlay(alignment: .topTrailing) { deep.padding(6) }
        .rotationEffect(.degrees([-1.0, 1, -0.5][turn]))
    }
}

/// A black record with two grooves.
struct Vinyl: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0x17122E))
            Circle().stroke(Color(hex: 0x3B3360), lineWidth: 2).padding(12)
            Circle().stroke(Color(hex: 0x3B3360), lineWidth: 2).padding(22)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// A ticket torn off along the bottom.
struct TicketShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        let teeth = 6
        let step = rect.width / CGFloat(teeth)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        for i in 0..<teeth {
            let right = rect.maxX - CGFloat(i) * step
            path.addLine(to: CGPoint(x: right - step / 2, y: rect.maxY - 12))
            path.addLine(to: CGPoint(x: right - step, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

/// The dashed spot the next find will take.
struct NextSpot: View {
    let world: World
    var height: CGFloat = 112

    var body: some View {
        Text("Next one\ngoes here")
            .font(.body(16, heavy: true))
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .foregroundStyle(world.ink)
            .padding(4)
            .frame(maxWidth: .infinity, minHeight: height)
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(world.theme.slot, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

/// The newest finds of a place other than the fridge and garage, with what they sit on.
struct PlaceFinds: View {
    let world: World
    /// Newest first, as everywhere else.
    let items: [FindDisplay]
    var compact = false
    let open: (FindDisplay) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Oldest of the newest three on the left, so the next one goes on the right.
        let shown = Array(items.prefix(3).reversed())
        let first = items.count - shown.count
        let columns = world.theme.find == .album ? 2 : 3
        let scale: CGFloat = compact ? 0.84 : 1
        let cells = shown.count < (columns == 2 ? 4 : 3)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: columns == 2 ? 14 : 10, alignment: .top),
                                 count: typeSize.isAccessibilitySize ? 2 : columns),
                  alignment: .leading, spacing: columns == 2 ? 20 : 10) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, item in
                Button { open(item) } label: {
                    PlaceFind(item: item, world: world, number: first + i + 1, scale: scale)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .background(alignment: .bottom) { shelf }
            }
            if cells {
                NextSpot(world: world, height: (world.theme.find == .album ? 116 : 180) * scale)
                    .background(alignment: .bottom) { shelf }
            }
        }
        .padding(.top, topGap)
        .background(alignment: .top) { line }
        .background(alignment: .bottom) { soil }
        .background(alignment: .leading) { pole }
    }

    private var topGap: CGFloat {
        switch world.theme.find {
        case .shirt, .lantern: 14
        case .ticket: 24
        case .poster: 14
        default: 0
        }
    }

    /// The clothesline, the string of lights, or the rail the tickets hang from.
    @ViewBuilder private var line: some View {
        switch world.theme.find {
        case .shirt, .lantern:
            Sag().stroke(world.theme.find == .shirt ? Color.white : Color(hex: 0xE8D9B0), lineWidth: 4)
                .frame(height: 16).padding(.horizontal, -14).padding(.top, 6)
        case .ticket:
            RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0x9FB0B8))
                .overlay(alignment: .bottom) { Color(hex: 0x7F929B).frame(height: 9) }
                .clipShape(.rect(cornerRadius: 12))
                .frame(height: 34).padding(.leading, -30).padding(.trailing, -8).padding(.top, 2)
        default: EmptyView()
        }
    }

    @ViewBuilder private var shelf: some View {
        if world.theme.find == .album {
            RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0xF2A65A))
                .frame(height: 12).padding(.horizontal, -7).offset(y: 12)
        }
    }

    @ViewBuilder private var soil: some View {
        if world.theme.find == .flower {
            UnevenRoundedRectangle(bottomTrailingRadius: 26, topTrailingRadius: 26)
                .fill(Color(hex: 0x8A4F2A))
                .overlay(alignment: .top) { Color(hex: 0xA4633A).frame(height: 9) }
                .frame(height: 70).padding(.leading, -30).padding(.trailing, -10).padding(.bottom, -30)
        }
    }

    @ViewBuilder private var pole: some View {
        if world.theme.find == .shirt {
            RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x8A4429))
                .frame(width: 12).frame(maxHeight: .infinity).offset(x: -20).padding(.bottom, -40)
        }
    }
}

private struct Sag: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY))
        return path
    }
}

/// How a find arrives, place by place. `landed` is the main move and `settled` the last beat.
struct Landing: ViewModifier {
    let style: FindStyle
    let landed: Bool
    let settled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var faded = false
    @State private var swing = 0.0

    func body(content: Content) -> some View {
        let still = reduceMotion || landed
        content
            .rotationEffect(.degrees(angle(still)), anchor: style == .shirt || style == .lantern ? .top : .bottom)
            .scaleEffect(x: 1, y: style == .flower && !still ? 0.05 : 1, anchor: .bottom)
            .scaleEffect(!still && (style == .note || style == .tool || style == .poster) ? 1.18 : 1)
            .offset(offset(still))
            .rotationEffect(.degrees(swing), anchor: style == .flower ? .bottom : .top)
            // With Reduce Motion it just fades in.
            .opacity(reduceMotion && !faded ? 0 : 1)
            .onAppear { if reduceMotion { withAnimation(.easeIn(duration: 0.3)) { faded = true } } }
            .onChange(of: settled) { _, done in
                guard done, !reduceMotion, [.flower, .shirt, .ticket].contains(style) else { return }
                // One small sway, swing or wiggle, then still.
                swing = style == .shirt ? 9 : 4
                withAnimation(.spring(duration: 0.4, bounce: 0.7)) { swing = 0 }
            }
    }

    private func angle(_ still: Bool) -> Double {
        switch style {
        case .note, .tool: still ? -3 : 4
        case .poster: still ? 0 : 7
        default: 0
        }
    }

    private func offset(_ still: Bool) -> CGSize {
        if still { return .zero }
        return switch style {
        case .note, .tool, .poster: CGSize(width: 0, height: -70)
        case .shirt: CGSize(width: 0, height: -34)
        case .lantern: CGSize(width: 0, height: -60)
        case .album: CGSize(width: -360, height: 0)
        case .ticket: CGSize(width: 360, height: 0)
        case .flower: .zero
        }
    }
}

/// A find's picture: their photo in a little frame, or the card's drawing.
struct FindArt: View {
    let item: FindDisplay
    var width: CGFloat
    var height: CGFloat

    var body: some View {
        if let photo = FindThumbnail.image(item.find.photoFile) {
            FindSnapshot(image: photo).frame(width: width, height: height)
        } else {
            Art(name: item.icon, width: width, height: height)
        }
    }
}

/// A photo with the white edge of a snapshot, cropped to fill whatever room it gets.
struct FindSnapshot: View {
    let image: UIImage

    var body: some View {
        let shape = min(max(image.size.width / max(image.size.height, 1), 0.75), 1.33)
        Color.clear
            .overlay { Image(uiImage: image).resizable().scaledToFill() }
            .clipped()
            .padding(3)
            .padding(.bottom, 4)
            .background(.white, in: .rect(cornerRadius: 3))
            .shadow(color: .black.opacity(0.22), radius: 2, y: 2)
            .aspectRatio(shape, contentMode: .fit)
            .rotationEffect(.degrees(-2))
            .accessibilityHidden(true)
    }
}

/// Small copies, so a wall of finds never decodes full photos.
@MainActor enum FindThumbnail {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(_ file: String?) -> UIImage? {
        guard let file else { return nil }
        if let kept = cache.object(forKey: file as NSString) { return kept }
        guard let full = UIImage(contentsOfFile: MediaStore().url(file).path) else { return nil }
        let scale = min(1, 360 / max(full.size.width, full.size.height, 1))
        let small = full.preparingThumbnail(of: CGSize(width: full.size.width * scale, height: full.size.height * scale)) ?? full
        cache.setObject(small, forKey: file as NSString)
        return small
    }
}
