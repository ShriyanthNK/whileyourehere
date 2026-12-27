import SwiftUI

/// Every number in the opening animation. Times are seconds from the first frame.
enum Opening {
    static let hold = 0.10
    static let windUp = 0.35          // tilt and grow, ends at 0.45
    static let winkStart = 0.18
    static let winkClose = 0.09
    static let winkShut = 0.10
    static let winkOpen = 0.08
    static let pullBack = 0.10        // ends at 0.55
    static let dive = 0.40            // ends at 0.95
    static let faceFade = 0.10
    static let holeDelay = 0.08
    static let landingStart = 0.65
    static let landing = 0.45         // ends at 1.10
    static let reducedFade = 0.20

    static let startTilt = -8.0
    static let winkTilt = 4.0
    static let grow = 1.08
    static let crouch = 0.94
    static let pageStart = 1.12
    /// How far the card itself zooms. The white face outruns it, so the screen goes white, not yellow.
    static let cardZoom = 2.4
    /// The white reaches the corners this long before the window finishes opening.
    static let whiteLead = 0.08
    static let smileWiden = 1.12
    /// Pink cheeks during the wink. 0 turns them off.
    static let blush = 0.85

    static let card = CGSize(width: 174, height: 237)
    static let border: CGFloat = 10.5
    static let corner: CGFloat = 24
    static let face: CGFloat = 102
}

/// What changes from frame to frame.
struct OpeningPose {
    var tilt = Opening.startTilt
    var scale = 1.0
    /// 0 is an open eye, 1 is the happy closed curve.
    var wink = 0.0
    var smile = 1.0
    var faceOpacity = 1.0
    /// Extra growth of the white face beyond the card.
    var bloom = 1.0
    /// Size of the round window onto the page, as a share of what covers the screen.
    var hole = 0.0
}

private struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.move(to: CGPoint(x: c.x - 20, y: c.y + 11))
        path.addQuadCurve(to: CGPoint(x: c.x + 20, y: c.y + 11), control: CGPoint(x: c.x, y: c.y + 32))
        return path
    }
}

private struct HappyEye: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height))
        return path
    }
}

/// The app icon's card, drawn in code so the face can move. The launch image is made from this too.
struct OpeningCard: View {
    var pose = OpeningPose()
    private let ink = Color(.sRGB, red: 0x17 / 255, green: 0x3B / 255, blue: 0x3D / 255)
    private let yellow = Color(.sRGB, red: 1, green: 0xC9 / 255, blue: 0x3F / 255)
    private let pink = Color(.sRGB, red: 1, green: 0x9A / 255, blue: 0xC4 / 255)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Opening.corner).fill(.white)
            RoundedRectangle(cornerRadius: Opening.corner - Opening.border).fill(yellow).padding(Opening.border)
            Circle().fill(.white).frame(width: Opening.face, height: Opening.face)
                .scaleEffect(pose.bloom)
            face.opacity(pose.faceOpacity)
        }
        .frame(width: Opening.card.width, height: Opening.card.height)
    }

    private var face: some View {
        ZStack {
            Circle().fill(ink).frame(width: 13.6, height: 13.6).offset(x: -16.8, y: -8.4)
            Circle().fill(ink).frame(width: 13.6, height: 13.6)
                .scaleEffect(y: 1 - 0.8 * pose.wink)
                .opacity(pose.wink < 0.6 ? 1 : 0)
                .offset(x: 16.8, y: -8.4)
            HappyEye().stroke(ink, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 14, height: 5)
                .scaleEffect(y: pose.wink)
                .opacity(pose.wink < 0.6 ? 0 : 1)
                .offset(x: 16.8, y: -8)
            Smile().stroke(ink, style: StrokeStyle(lineWidth: 6.8, lineCap: .round))
                .frame(width: Opening.face, height: Opening.face)
                .scaleEffect(x: pose.smile)
            ForEach([-1.0, 1.0], id: \.self) { side in
                Ellipse().fill(pink).frame(width: 13, height: 8)
                    .offset(x: side * 33, y: 7)
                    .opacity(pose.wink * Opening.blush)
            }
        }
    }
}
