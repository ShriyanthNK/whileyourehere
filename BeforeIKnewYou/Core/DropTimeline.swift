import Foundation

/// "Reminder drop": where everything is, `t` seconds in. Every timing to tweak is here.
enum DropTimeline {
    // 1. The box falls in from above, goes a little too far and settles.
    static let fall = 0.30, land = 0.40, fallPast = 14.0
    // 2. It buzzes like a phone, twice over, then holds long enough to be read.
    static let buzzes = [0.40...1.00, 1.25...1.85], buzzTilt = 5.0, buzzShakes = 6.0, faceGrow = 0.18
    static let taps = [0.40, 0.55, 0.70, 0.85, 1.25, 1.40, 1.55, 1.70]
    // 3. It lifts a touch, then drops to its spot, pulling the page down.
    static let pullStart = 2.30, lift = 0.08, liftBy = 10.0, pullDown = 0.27, pullPast = 24.0, pullEnd = 2.85
    /// How far the shade's edge curls up toward the sides of the screen.
    static let sag = 18.0
    // 4. The cards swing in as the page passes them.
    static let cardStart = 2.48, cardStagger = 0.08, cardSwing = 0.34
    // 5. The blue fills the rest and the bottom pops in.
    static let fillEnd = 3.03, buttonStart = 2.92, buttonStagger = 0.06, buttonPop = 0.16
    static let end = 3.20

    struct Layout: Equatable {
        /// The box's top while it buzzes, just under the safe area.
        var restTop: Double
        /// The box's top in its real place on the page.
        var targetTop: Double
        var height: Double
        var screenHeight: Double
    }

    static func boxTop(_ t: Double, _ l: Layout) -> Double {
        let above = -l.height - 24
        let lifted = l.restTop - liftBy
        let past = l.targetTop + pullPast
        if t < fall { return mix(above, l.restTop + fallPast, pow(part(t, 0, fall), 2)) }
        if t < land { return mix(l.restTop + fallPast, l.restTop, smooth(part(t, fall, land))) }
        if t < pullStart { return l.restTop }
        if t < pullStart + lift { return mix(l.restTop, lifted, smooth(part(t, pullStart, pullStart + lift))) }
        let bottom = pullStart + lift + pullDown
        if t < bottom { return mix(lifted, past, smooth(part(t, pullStart + lift, bottom))) }
        return mix(past, l.targetTop, smooth(part(t, bottom, pullEnd)))
    }

    /// The bottom of the blue page. It rides the middle of the box, then carries on alone.
    static func edge(_ t: Double, _ l: Layout) -> Double {
        if t < pullStart { return 0 }
        if t < pullEnd {
            return (boxTop(t, l) + l.height / 2) * smooth(part(t, pullStart, pullStart + lift))
        }
        return mix(l.targetTop + l.height / 2, l.screenHeight, smooth(part(t, pullEnd, fillEnd)))
    }

    static func curl(_ t: Double) -> Double {
        sag * smooth(part(t, pullStart, pullStart + lift)) * (1 - smooth(part(t, pullEnd, fillEnd)))
    }

    /// How far through a buzz `t` is, or nil between them.
    private static func buzzing(_ t: Double) -> Double? {
        buzzes.first { $0.contains(t) }.map { part(t, $0.lowerBound, $0.upperBound) }
    }

    static func angle(_ t: Double) -> Double {
        guard let p = buzzing(t), p > 0, p < 1 else { return 0 }
        return buzzTilt * sin(p * buzzShakes * 2 * .pi) * (1 - p * 0.5)
    }

    static func faceScale(_ t: Double) -> Double { 1 + faceGrow * sin((buzzing(t) ?? 0) * .pi) }

    static func shadow(_ t: Double) -> Double { 1 - part(t, pullStart + lift, pullEnd) }

    /// 0 hidden to 1 in place, overshooting on the way.
    static func card(_ index: Int, _ t: Double) -> Double {
        let start = cardStart + Double(index) * cardStagger
        return bounce(part(t, start, start + cardSwing))
    }

    static func button(_ index: Int, _ t: Double) -> Double {
        let start = buttonStart + Double(index) * buttonStagger
        return bounce(part(t, start, start + buttonPop))
    }

    private static func part(_ t: Double, _ from: Double, _ to: Double) -> Double {
        t >= to - 0.0001 ? 1 : max(0, (t - from) / (to - from))
    }
    private static func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { p >= 1 ? b : a + (b - a) * p }
    private static func smooth(_ p: Double) -> Double { p * p * (3 - 2 * p) }
    private static func bounce(_ p: Double) -> Double {
        p >= 1 ? 1 : p <= 0 ? 0 : 1 + 2.7 * pow(p - 1, 3) + 1.7 * pow(p - 1, 2)
    }
}
