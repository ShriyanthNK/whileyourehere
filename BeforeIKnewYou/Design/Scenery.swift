import SwiftUI

/// What's behind a place's pages. On Home, `ground` says where the land or counter starts.
struct PageBackground: View {
    let color: Color
    var scenery = Scenery.plain
    /// The finds area on Home, in screen coordinates.
    var ground: CGRect?

    var body: some View {
        ZStack {
            color
            switch scenery {
            case .pegboard: pegs
            case .stripes: stripes
            case .campsite:
                stars
                if let ground { trees(ground) }
            case .garden:
                if let ground { land(from: ground.minY + ground.height * 0.34, color: Color(hex: 0x8FD86F)) }
            case .backyard:
                if let ground { hill(ground) }
            case .diner:
                if let ground { counter(from: ground.maxY - 30) }
            case .plain: EmptyView()
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var pegs: some View {
        Canvas { context, size in
            for x in stride(from: 13.0, to: size.width, by: 26) {
                for y in stride(from: 13.0, to: size.height, by: 26) {
                    context.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(.pegDot.opacity(0.3)))
                }
            }
        }
    }

    private var stripes: some View {
        Canvas { context, size in
            for x in stride(from: 26.0, to: size.width, by: 52) {
                context.fill(Path(CGRect(x: x, y: 0, width: 26, height: size.height)), with: .color(Color(hex: 0xFFA5BE)))
            }
        }
    }

    private var stars: some View {
        Canvas { context, size in
            // Fixed spots, so they never twinkle about between redraws.
            let spots: [(Double, Double, Double)] = [(0.03, 0.08, 3), (0.46, 0.03, 4), (0.63, 0.02, 3), (0.41, 0.09, 3),
                                                     (0.96, 0.1, 3.5), (0.03, 0.36, 3.5), (0.85, 0.36, 3), (0.2, 0.01, 2)]
            for (x, y, r) in spots {
                context.fill(Path(ellipseIn: CGRect(x: x * size.width, y: y * size.height, width: r * 2, height: r * 2)),
                             with: .color(Color(hex: 0xFFF3C4)))
            }
        }
    }

    private func land(from top: CGFloat, color: Color) -> some View {
        Canvas { context, size in
            context.fill(Path(CGRect(x: 0, y: top, width: size.width, height: max(0, size.height - top))),
                         with: .color(color))
        }
    }

    private func hill(_ area: CGRect) -> some View {
        Canvas { context, size in
            context.fill(Path(ellipseIn: CGRect(x: size.width - 208, y: -74, width: 92, height: 180)
                .insetBy(dx: 0, dy: 44)), with: .color(.yellow))
            let top = area.minY + area.height * 0.7
            var path = Path()
            path.move(to: CGPoint(x: 0, y: top + 20))
            path.addQuadCurve(to: CGPoint(x: size.width * 0.5, y: top), control: CGPoint(x: size.width * 0.25, y: top - 22))
            path.addQuadCurve(to: CGPoint(x: size.width, y: top + 14), control: CGPoint(x: size.width * 0.75, y: top + 44))
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: size.height))
            context.fill(path, with: .color(Color(hex: 0x6CC46A)))
        }
    }

    private func trees(_ area: CGRect) -> some View {
        Canvas { context, size in
            let base = area.maxY - 26
            let peaks: [(Double, Double)] = [(0.1, 0.36), (0.3, 0.66), (0.54, 0.3), (0.8, 0.46), (0.97, 0.24)]
            for (x, h) in peaks {
                var tree = Path()
                tree.move(to: CGPoint(x: x * size.width, y: base - area.height * h))
                tree.addLine(to: CGPoint(x: x * size.width + 90, y: base))
                tree.addLine(to: CGPoint(x: x * size.width - 90, y: base))
                context.fill(tree, with: .color(Color(hex: 0x1C5A4C)))
            }
            context.fill(Path(CGRect(x: 0, y: base - 1, width: size.width, height: max(0, size.height - base + 1))),
                         with: .color(Color(hex: 0x174A3F)))
        }
    }

    private func counter(from top: CGFloat) -> some View {
        Canvas { context, size in
            context.fill(Path(CGRect(x: 0, y: top, width: size.width, height: max(0, size.height - top))),
                         with: .color(Color(hex: 0xD8321F)))
            context.fill(Path(CGRect(x: 0, y: top, width: size.width, height: 26)), with: .color(.white))
            for (i, x) in stride(from: 0.0, to: size.width, by: 13).enumerated() {
                context.fill(Path(CGRect(x: x, y: top + (i % 2 == 0 ? 13 : 0), width: 13, height: 13)),
                             with: .color(Color(hex: 0xD8321F)))
            }
        }
    }
}
