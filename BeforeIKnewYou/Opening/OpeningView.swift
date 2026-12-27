import SwiftUI

extension EnvironmentValues {
    /// False while the opening animation covers the page, so the page sits still underneath it.
    @Entry var openingDone = true
}

/// "Wink and zoom": the logo card winks, then you dive through its face into the page.
struct OpeningContainer<Page: View>: View {
    let plays: Bool
    @ViewBuilder var page: Page

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = false
    @State private var open = false
    @State private var done = false
    @State private var faded = false

    init(plays: Bool, @ViewBuilder page: () -> Page) {
        self.plays = plays
        self.page = page()
    }

    private var covering: Bool { plays && !done }

    var body: some View {
        let covering = covering
        ZStack {
            page
                .environment(\.openingDone, !covering)
                .keyframeAnimator(initialValue: covering && !reduceMotion ? Opening.pageStart : 1.0,
                                  trigger: started) { content, scale in
                    content.scaleEffect(covering ? scale : 1)
                } keyframes: { _ in
                    LinearKeyframe(Opening.pageStart, duration: Opening.landingStart)
                    SpringKeyframe(1.0, duration: Opening.landing, spring: .init(duration: Opening.landing, bounce: 0.08))
                }
            if covering {
                cover
                    .contentShape(.rect)
                    .onTapGesture { done = true }
                    // Once the page shows through, taps belong to it.
                    .allowsHitTesting(!open)
                    .accessibilityHidden(true)
                    .ignoresSafeArea()
            }
        }
        .task { await play() }
    }

    private var cover: some View {
        GeometryReader { proxy in
            // Enough to reach the corners from the center.
            let reach = hypot(proxy.size.width, proxy.size.height) / 2 + 4
            KeyframeAnimator(initialValue: OpeningPose(), trigger: started) { pose in
                ZStack {
                    Color(.sRGB, red: 0x8F / 255, green: 0xD6 / 255, blue: 0xCB / 255)
                    OpeningCard(pose: pose)
                        .rotationEffect(.degrees(pose.tilt))
                        .scaleEffect(pose.scale)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .mask {
                    Path { path in
                        path.addRect(CGRect(origin: .zero, size: proxy.size))
                        let r = reach * pose.hole
                        path.addEllipse(in: CGRect(x: proxy.size.width / 2 - r, y: proxy.size.height / 2 - r,
                                                   width: r * 2, height: r * 2))
                    }
                    .fill(style: FillStyle(eoFill: true))
                }
                .opacity(faded ? 0 : 1)
            } keyframes: { _ in
                let full = reach / (Opening.face / 2) * 1.04
                KeyframeTrack(\.tilt) {
                    LinearKeyframe(Opening.startTilt, duration: Opening.hold)
                    CubicKeyframe(Opening.winkTilt, duration: Opening.windUp)
                }
                KeyframeTrack(\.scale) {
                    LinearKeyframe(1, duration: Opening.hold)
                    CubicKeyframe(Opening.grow, duration: Opening.windUp)
                    CubicKeyframe(Opening.crouch, duration: Opening.pullBack)
                    LinearKeyframe(Opening.cardZoom, duration: Opening.dive, timingCurve: .easeIn)
                }
                KeyframeTrack(\.bloom) {
                    LinearKeyframe(1, duration: Opening.hold + Opening.windUp + Opening.pullBack)
                    LinearKeyframe(full / Opening.cardZoom, duration: Opening.dive - Opening.whiteLead,
                                   timingCurve: .easeIn)
                }
                KeyframeTrack(\.wink) {
                    LinearKeyframe(0, duration: Opening.winkStart)
                    CubicKeyframe(1, duration: Opening.winkClose)
                    LinearKeyframe(1, duration: Opening.winkShut)
                    CubicKeyframe(0, duration: Opening.winkOpen)
                }
                KeyframeTrack(\.smile) {
                    LinearKeyframe(1, duration: Opening.winkStart)
                    CubicKeyframe(Opening.smileWiden, duration: Opening.winkClose + Opening.winkShut)
                }
                KeyframeTrack(\.faceOpacity) {
                    LinearKeyframe(1, duration: Opening.hold + Opening.windUp + Opening.pullBack)
                    LinearKeyframe(0, duration: Opening.faceFade)
                }
                KeyframeTrack(\.hole) {
                    LinearKeyframe(0, duration: Opening.hold + Opening.windUp + Opening.pullBack + Opening.holeDelay)
                    LinearKeyframe(1, duration: Opening.dive - Opening.holeDelay, timingCurve: .easeIn)
                }
            }
        }
        .ignoresSafeArea()
    }

    private func play() async {
        guard covering, !started else { return }
        if reduceMotion {
            withAnimation(.linear(duration: Opening.reducedFade)) { faded = true }
            open = true
            try? await Task.sleep(for: .seconds(Opening.reducedFade))
            done = true
            return
        }
        started = true
        let diveStart = Opening.hold + Opening.windUp + Opening.pullBack
        try? await Task.sleep(for: .seconds(Opening.winkStart))
        guard !done else { return }
        Haptics.light()
        try? await Task.sleep(for: .seconds(diveStart + Opening.holeDelay - Opening.winkStart))
        open = true
        try? await Task.sleep(for: .seconds(Opening.landingStart + Opening.landing - diveStart - Opening.holeDelay))
        done = true
    }
}
