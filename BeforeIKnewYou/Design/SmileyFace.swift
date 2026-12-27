import SwiftUI

/// The logo's smiley, the app's one character: a white circle, two eyes and a mouth.
/// On Dad's pages it wears the sunglasses from the Welcome screen. Each reaction plays once.
struct SmileyFace: View {
    enum Reaction {
        /// Just there.
        case rest
        /// Left, right, back: waiting for an answer.
        case glance
        /// A find has landed.
        case grin
        /// Calm and friendly, for when it feels awkward.
        case calm
        /// It counts.
        case nod
        /// The same wink as the app opening.
        case wink
    }

    var world = World.fridge
    var reaction = Reaction.rest
    var size: CGFloat = 56
    /// Seconds to wait so the screen is settled before reacting.
    var delay = 0.3

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var played = false

    private struct Pose {
        var look = 0.0
        var grin = 0.0
        var wink = 0.0
        var dip = 0.0
        var soft = 0.0
    }

    /// Where the face ends up, and all that shows with Reduce Motion on.
    private var last: Pose {
        var pose = Pose()
        if reaction == .grin { pose.grin = 1 }
        if reaction == .calm { pose.soft = 1 }
        return pose
    }

    var body: some View {
        Group {
            if reduceMotion || reaction == .rest {
                drawing(last)
            } else {
                KeyframeAnimator(initialValue: Pose(), trigger: played) { pose in
                    drawing(pose)
                } keyframes: { _ in
                    // Every reaction is done in under 0.6 seconds.
                    KeyframeTrack(\.look) {
                        CubicKeyframe(reaction == .glance ? -1 : 0, duration: 0.16)
                        CubicKeyframe(reaction == .glance ? 1 : 0, duration: 0.24)
                        CubicKeyframe(0, duration: 0.16)
                    }
                    KeyframeTrack(\.grin) {
                        SpringKeyframe(reaction == .grin ? 1 : 0, duration: 0.45, spring: .bouncy)
                    }
                    KeyframeTrack(\.wink) {
                        CubicKeyframe(reaction == .wink ? 1 : 0, duration: Opening.winkClose)
                        LinearKeyframe(reaction == .wink ? 1 : 0, duration: Opening.winkShut)
                        CubicKeyframe(0, duration: Opening.winkOpen)
                    }
                    KeyframeTrack(\.dip) {
                        CubicKeyframe(reaction == .nod ? 1 : 0, duration: 0.18)
                        CubicKeyframe(0, duration: 0.18)
                        CubicKeyframe(reaction == .nod ? 0.5 : 0, duration: 0.1)
                        CubicKeyframe(0, duration: 0.1)
                    }
                    KeyframeTrack(\.soft) {
                        CubicKeyframe(reaction == .calm ? 1 : 0, duration: 0.4)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            try? await Task.sleep(for: .seconds(delay))
            played = true
        }
    }

    /// Drawn on the card art's 68-point face and scaled, so every face matches.
    private func drawing(_ pose: Pose) -> some View {
        let ink = world == .garage ? Color.brown : .ink
        return ZStack {
            Circle().fill(.white)
            ZStack {
                if world == .garage {
                    shades(pose, ink: ink)
                } else {
                    eyes(pose, ink: ink)
                }
                mouth(pose, ink: ink)
            }
            .offset(x: pose.look * 6, y: pose.dip * 6)
        }
        .frame(width: 68, height: 68)
        .scaleEffect(size / 68)
    }

    private func eyes(_ pose: Pose, ink: Color) -> some View {
        ZStack {
            Circle().fill(ink).frame(width: 9, height: 9).offset(x: -11, y: -5)
            Circle().fill(ink).frame(width: 9, height: 9)
                .scaleEffect(y: 1 - 0.8 * pose.wink)
                .opacity(pose.wink < 0.6 ? 1 : 0)
                .offset(x: 11, y: -5)
            Arc(from: 0, depth: -6).stroke(ink, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 10, height: 4)
                .opacity(pose.wink < 0.6 ? 0 : 1)
                .offset(x: 11, y: -5)
        }
    }

    private func shades(_ pose: Pose, ink: Color) -> some View {
        ZStack {
            Capsule().fill(ink).frame(width: 23, height: 7).offset(x: -11, y: -8)
            Capsule().fill(ink).frame(width: 23, height: 7)
                .opacity(pose.wink < 0.6 ? 1 : 0)
                .offset(x: 11, y: -8)
            Arc(from: 0, depth: -8).stroke(ink, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                .frame(width: 14, height: 4)
                .opacity(pose.wink < 0.6 ? 0 : 1)
                .offset(x: 11, y: -8)
        }
    }

    private func mouth(_ pose: Pose, ink: Color) -> some View {
        // A grin is the same mouth, wider, deeper and filled in.
        // Dad's mouth is a little wider and flatter, as on his card back.
        let flat = world == .garage
        let width = (flat ? 30 : 26) + 8 * pose.grin - 2 * pose.soft
        let depth = (flat ? 9 : 14) + (flat ? 13 : 8) * pose.grin - (flat ? 2 : 4) * pose.soft
        return ZStack {
            Arc(from: 0, depth: depth).fill(ink).opacity(min(max(pose.grin, 0), 1))
            Arc(from: 0, depth: depth).stroke(ink, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
        }
        .frame(width: width, height: 8)
        .offset(y: flat ? 14 : 11)
    }

    /// A curve between the two top corners. A positive depth smiles, a negative one arches.
    private struct Arc: Shape {
        var from: CGFloat
        var depth: CGFloat

        func path(in rect: CGRect) -> Path {
            var path = Path()
            let y = depth < 0 ? rect.maxY : rect.minY
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: y), control: CGPoint(x: rect.midX, y: y + depth))
            return path
        }
    }
}
