import SwiftUI

extension EnvironmentValues {
    /// Whose place the screen is themed for.
    @Entry var world = World.fridge
    /// True on phones with a home indicator, which already gives the tab bar its bottom space.
    @Entry var hasBottomInset = true
    /// The smallest phones, where the usual sizes run under the bottom button.
    @Entry var shortScreen = false
}

struct Heading: View {
    let text: String
    var size: CGFloat = 33
    var world: World = .fridge
    var centered = false
    var isHeader = true

    var body: some View {
        // One view per word, so lines can sit tight and break evenly.
        BalancedLines(space: size * 0.24, pitch: world.headingFont == "LilitaOne" ? 0.94 : 0.68, centered: centered) {
            ForEach(Array(text.split(separator: " ").enumerated()), id: \.offset) { _, word in
                Text(word).font(.head(size, world)).lineLimit(1).minimumScaleFactor(0.5)
            }
        }
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        // VoiceOver reads it as one sentence, not word by word.
        .accessibilityRepresentation { Text(text).accessibilityAddTraits(isHeader ? .isHeader : []) }
    }
}

/// Lays words out in as few lines as fit, then evens the lines up so no word is left alone.
struct BalancedLines: Layout {
    var space: CGFloat
    /// Distance between lines as a share of the font's own line height.
    var pitch: CGFloat
    var centered: Bool

    private func sizes(_ subviews: Subviews, width: CGFloat) -> [CGSize] {
        subviews.map { view in
            let ideal = view.sizeThatFits(.unspecified)
            return ideal.width <= width ? ideal : view.sizeThatFits(.init(width: width, height: nil))
        }
    }

    private func wrap(_ sizes: [CGSize], width: CGFloat) -> [Range<Int>] {
        var lines: [Range<Int>] = []
        var start = 0
        var used: CGFloat = 0
        for (i, size) in sizes.enumerated() {
            let next = used == 0 ? size.width : used + space + size.width
            if next > width, i > start {
                lines.append(start..<i)
                start = i
                used = size.width
            } else {
                used = next
            }
        }
        if start < sizes.count { lines.append(start..<sizes.count) }
        return lines
    }

    private func balanced(_ sizes: [CGSize], width: CGFloat) -> [Range<Int>] {
        let count = wrap(sizes, width: width).count
        guard count > 1 else { return wrap(sizes, width: width) }
        var low = sizes.map(\.width).max() ?? 0
        var high = width
        while high - low > 1 {
            let middle = (low + high) / 2
            if wrap(sizes, width: middle).count > count { low = middle } else { high = middle }
        }
        return wrap(sizes, width: high)
    }

    private func lineWidth(_ line: Range<Int>, _ sizes: [CGSize]) -> CGFloat {
        sizes[line].map(\.width).reduce(0, +) + space * CGFloat(line.count - 1)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let sizes = sizes(subviews, width: width)
        let lines = balanced(sizes, width: width)
        let line = sizes.map(\.height).max() ?? 0
        let widest = lines.map { lineWidth($0, sizes) }.max() ?? 0
        // A little room above and below for the tall strokes.
        return CGSize(width: widest, height: line * pitch * CGFloat(lines.count) + line * 0.1)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        // A point of slack, or rounding can push a word onto a line that wasn't measured.
        let width = bounds.width + 1
        let sizes = sizes(subviews, width: width)
        let line = sizes.map(\.height).max() ?? 0
        for (row, words) in balanced(sizes, width: width).enumerated() {
            var x = bounds.minX + (centered ? (bounds.width - lineWidth(words, sizes)) / 2 : 0)
            let y = bounds.minY + line * pitch * (CGFloat(row) + 0.5) + line * 0.05
            for i in words {
                subviews[i].place(at: CGPoint(x: x, y: y), anchor: .leading, proposal: .init(sizes[i]))
                x += sizes[i].width + space
            }
        }
    }
}

struct BodyText: View {
    let text: String
    var size: CGFloat = 16
    var heavy = false
    var centered = false

    var body: some View {
        Text(CardText.balanced(text))
            .font(.body(size, heavy: heavy))
            .multilineTextAlignment(centered ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A screen that fills the phone, scrolls when text is large, and keeps its buttons in reach.
struct Page<Content: View, Footer: View>: View {
    var background: Color
    var ink: Color = .ink
    var scenery = Scenery.plain
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 0) { content }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 8)
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
                        .contentShape(.rect)
                        .onTapGesture {
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                            to: nil, from: nil, for: nil)
                        }
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
            }
            VStack(spacing: 0) { footer }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .foregroundStyle(ink)
        .font(.body())
        .background { PageBackground(color: background, scenery: scenery) }
    }
}

/// Art from the asset catalog, sized to fit and hidden from VoiceOver.
struct Art: View {
    let name: String
    var width: CGFloat
    var height: CGFloat

    var body: some View {
        Image(name).resizable().scaledToFit().frame(width: width, height: height).accessibilityHidden(true)
    }
}

struct SeasonDots: View {
    let season: Int
    let done: Int
    let total: Int
    var size: CGFloat = 26
    var ink: Color = .ink
    var emptyFill = Color.white.opacity(0.6)
    /// Holds the newest dot back until the find has landed.
    var showNewest = true

    var body: some View {
        HStack(spacing: size > 20 ? 9 : 6) {
            ForEach(0..<total, id: \.self) { i in
                let filled = i < done && (showNewest || i < done - 1)
                Circle()
                    .fill(filled ? Color.dotColors[i % Color.dotColors.count] : emptyFill)
                    .overlay { Circle().strokeBorder(ink, lineWidth: 3) }
                    .frame(width: size, height: size)
                    .scaleEffect(filled || i != done - 1 ? 1 : 0.7)
            }
        }
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Season \(season), \(done) of \(total) done")
    }
}

/// A card lying face down.
struct CardBack: View {
    let world: World
    var width: CGFloat = 116
    var height: CGFloat = 158
    var border: CGFloat = 7
    var radius: CGFloat = 16

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(world.cardBack)
            .overlay {
                if let art = world.theme.cardArt {
                    Image(art).resizable().scaledToFit().padding(border)
                } else {
                    FaceBack(dot: world.theme.cardDot).padding(border).clipped()
                }
            }
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.white, lineWidth: border) }
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }
}

/// Two dots and the face, as drawn on a 102 by 144 card.
struct FaceBack: View {
    let dot: Color

    var body: some View {
        Canvas { context, size in
            let k = min(size.width / 102, size.height / 144)
            context.translateBy(x: (size.width - 102 * k) / 2, y: (size.height - 144 * k) / 2)
            context.scaleBy(x: k, y: k)
            func circle(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color))
            }
            circle(16, 20, 12, dot)
            circle(86, 124, 16, dot)
            circle(51, 72, 34, .white)
            circle(40, 67, 4.5, .ink)
            circle(62, 67, 4.5, .ink)
            var mouth = Path()
            mouth.move(to: CGPoint(x: 38, y: 79))
            mouth.addQuadCurve(to: CGPoint(x: 64, y: 79), control: CGPoint(x: 51, y: 93))
            context.stroke(mouth, with: .color(.ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        }
    }
}

/// The striped "Top secret" card on the garage wall.
struct SecretCard: View {
    var body: some View {
        ZStack {
            Color.mustard
            Canvas { context, size in
                for x in stride(from: -size.height, to: size.width + size.height, by: 45.25) {
                    var stripe = Path()
                    stripe.move(to: CGPoint(x: x, y: size.height))
                    stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                    context.stroke(stripe, with: .color(.brown), lineWidth: 16)
                }
            }
            Text("Top\nsecret")
                .font(.custom("LilitaOne", size: 18, relativeTo: .headline))
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.brown)
                .padding(8)
                .background(.white, in: .rect(cornerRadius: 8))
        }
        .clipShape(.rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 7) }
        .frame(width: 116, height: 158)
        .accessibilityHidden(true)
    }
}

/// The overlapping pair on Welcome. Dealt in once, and fanned again with a tap.
struct CardPair: View {
    var dealt = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var down = false
    @State private var fanned = false
    @Environment(\.openingDone) private var openingDone

    var body: some View {
        let there = !dealt || down || reduceMotion || !openingDone
        let spread: Double = fanned ? 1 : 0
        ZStack(alignment: .topLeading) {
            CardBack(world: .fridge)
                .rotationEffect(.degrees(there ? -9 - 8 * spread : -50))
                .offset(x: there ? 10 - 22 * spread : -240, y: there ? 0 : 120)
            CardBack(world: .garage)
                .rotationEffect(.degrees(there ? 8 + 8 * spread : 50))
                .offset(x: there ? 108 + 22 * spread : 360, y: there ? 0 : 120)
        }
        .frame(width: 232, height: 168, alignment: .topLeading)
        .contentShape(.rect)
        .onTapGesture {
            guard !reduceMotion else { return }
            withAnimation(.spring(duration: 0.35, bounce: 0.5)) { fanned.toggle() }
        }
        .onAppear {
            guard openingDone else { down = true; return }
            withAnimation(.spring(duration: 0.6, bounce: 0.35).delay(0.1)) { down = true }
        }
        .accessibilityHidden(true)
    }
}

struct Pill: View {
    let text: String
    var fill: Color = .white
    var ink: Color = .ink

    var body: some View {
        Text(text).font(.body(16, heavy: true)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(fill, in: .capsule)
    }
}

struct Tag: View {
    let text: String
    let fill: Color

    var body: some View {
        Text(text).font(.body(15, heavy: true)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 14).padding(.vertical, 5)
            .background(fill, in: .capsule)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// The person's name at the top. Opens the switch sheet.
struct PersonPill: View {
    let name: String
    let world: World
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(name).font(.head(27, world)).lineLimit(1).minimumScaleFactor(0.6).truncationMode(.tail)
                Image(systemName: "chevron.down").font(.callout.weight(.black))
            }
            .foregroundStyle(world.theme.onNamePill)
            .padding(.horizontal, 18)
            .frame(minHeight: 50)
            .background(world.theme.namePill, in: .capsule)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .layoutPriority(1)
        .accessibilityLabel("\(name), switch person")
        .accessibilityIdentifier("switch person")
    }
}

/// The inside of a bottom sheet, sized to what it holds. The system does the sliding and dragging.
struct BottomSheet<Content: View>: View {
    let close: () -> Void
    @ViewBuilder var content: Content
    @State private var height: CGFloat = 460

    var body: some View {
        ScrollView {
            VStack(spacing: 10) { content }
                .padding(.horizontal, 20).padding(.top, 26).padding(.bottom, 12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .font(.body())
        .foregroundStyle(Color.ink)
        .presentationDetents([.height(height)])
        .presentationBackground(.white)
        .presentationCornerRadius(32)
        .accessibilityAction(.escape, close)
    }
}
