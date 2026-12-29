import AppKit
import CoreText
let a = CommandLine.arguments
let mode = a[1], proj = a[2], raw = a[3]
for f in ["Baloo2_800ExtraBold","Nunito_800ExtraBold"] {
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(proj)/BeforeIKnewYou/Resources/Fonts/\(f).ttf") as CFURL, .process, nil)
}
func rgb(_ h: Int, _ al: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(h>>16&255)/255, green: CGFloat(h>>8&255)/255, blue: CGFloat(h&255)/255, alpha: al) }
let ink = 0x173B3C, yellow = 0xFFC93C, pink = 0xFF5C8D, mint = 0x8FD8CC
// Coordinates below are measured from the top left, as in Apple's templates.
func context(_ w: Int, _ h: Int) -> CGContext {
    let cg = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    cg.translateBy(x: 0, y: CGFloat(h)); cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    return cg
}
func wave(_ w: CGFloat, _ base: CGFloat, _ amp: CGFloat, _ thick: CGFloat, _ color: Int, _ phase: CGFloat) {
    // Filled as one shape; a thick stroke leaves faint seams.
    let xs = Array(stride(from: CGFloat(-200), through: w+200, by: 8))
    func y(_ x: CGFloat, _ side: CGFloat) -> NSPoint {
        let slope = amp / 620 * cos(x / 620 + phase), n = (1 + slope*slope).squareRoot()
        return NSPoint(x: x - side * thick/2 * slope / n, y: base + amp * sin(x / 620 + phase) + side * thick/2 / n)
    }
    let p = NSBezierPath()
    p.move(to: y(xs[0], -1))
    for x in xs { p.line(to: y(x, -1)) }
    for x in xs.reversed() { p.line(to: y(x, 1)) }
    p.close(); rgb(color).setFill(); p.fill()
}
func text(_ s: String, _ size: CGFloat, _ rect: NSRect, _ color: Int, _ align: NSTextAlignment) {
    let p = NSMutableParagraphStyle(); p.alignment = align; p.lineHeightMultiple = 0.8
    NSAttributedString(string: s, attributes: [.font: NSFont(name: "Baloo2-ExtraBold", size: size)!, .foregroundColor: rgb(color), .paragraphStyle: p])
        .draw(with: rect, options: [.usesLineFragmentOrigin])
}
func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: NSColor) { c.setFill(); NSBezierPath(ovalIn: NSRect(x: x-r, y: y-r, width: r*2, height: r*2)).fill() }
func card(_ cg: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ deg: CGFloat, flip: CGFloat) {
    // flip: 0 shows the back, 1 shows the question.
    let h = w * 1.4
    let front = flip > 0.5
    let squeeze = max(0.02, abs(cos(flip * .pi)))
    cg.saveGState()
    cg.translateBy(x: x, y: y); cg.rotate(by: deg * .pi / 180); cg.scaleBy(x: squeeze, y: 1)
    cg.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: NSColor.black.withAlphaComponent(0.4).cgColor)
    let r = NSRect(x: -w/2, y: -h/2, width: w, height: h)
    rgb(front ? 0xFFFFFF : yellow).setFill(); NSBezierPath(roundedRect: r, xRadius: w*0.11, yRadius: w*0.11).fill()
    cg.setShadow(offset: .zero, blur: 0, color: nil)
    let edge = NSBezierPath(roundedRect: r.insetBy(dx: w*0.045, dy: w*0.045), xRadius: w*0.08, yRadius: w*0.08)
    edge.lineWidth = w*0.022; rgb(front ? yellow : 0xFFFFFF).setStroke(); edge.stroke()
    if front {
        // The guitar is cut from the real card screen, so it matches the screenshots.
        let shot = NSImage(contentsOfFile: "\(raw)/mission.png")!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
        let guitar = NSImage(cgImage: shot.cropping(to: CGRect(x: 540, y: 575, width: 240, height: 420))!, size: NSSize(width: 240, height: 420))
        let gh = w*0.62, gw = gh * 240 / 420
        guitar.draw(in: NSRect(x: -gw/2, y: -h*0.45, width: gw, height: gh), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        text("Find out what Mom\nwanted to be before\nbecoming your mom.", w*0.088, NSRect(x: -w/2, y: w*0.08, width: w, height: w*0.55), ink, .center)
    } else {
        dot(0, 0, w*0.27, rgb(0xFFFFFF))
        dot(-w*0.09, -w*0.05, w*0.033, rgb(ink)); dot(w*0.09, -w*0.05, w*0.033, rgb(ink))
        let s = NSBezierPath(); s.move(to: NSPoint(x: -w*0.11, y: w*0.06))
        s.curve(to: NSPoint(x: w*0.11, y: w*0.06), controlPoint1: NSPoint(x: -w*0.05, y: w*0.17), controlPoint2: NSPoint(x: w*0.05, y: w*0.17))
        s.lineWidth = w*0.033; s.lineCapStyle = .round; rgb(ink).setStroke(); s.stroke()
    }
    cg.restoreGState()
}
func ease(_ t: CGFloat) -> CGFloat { let x = min(1, max(0, t)); return x*x*(3-2*x) }

if mode == "header" {
    let w = 3840, h = 1646, fps = 30, secs = 8
    for f in 0..<(fps*secs) {
        autoreleasepool {
            let cg = context(w, h), t = CGFloat(f) / CGFloat(fps), loop = t / CGFloat(secs) * 2 * .pi
            rgb(ink).setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
            wave(CGFloat(w), 1330, 150, 230, yellow, loop)
            wave(CGFloat(w), 1500, 130, 90, pink, loop + 2.2)
            for (i, (x, y, d)) in [(330.0, 420.0, -16.0), (720.0, 900.0, 12.0), (3150.0, 330.0, 14.0), (3520.0, 880.0, -11.0)].enumerated() {
                card(cg, x, y + 34 * sin(loop + Double(i) * 1.7), 250, d, flip: 0)
            }
            text("Get to know\nthem as people", 112, NSRect(x: 1080, y: 660, width: 900, height: 420), 0xFFFFFF, .center)
            let bob = 14 * sin(loop * 2)
            let flip = ease((t - 1.6) / 0.7) - ease((t - 6.2) / 0.7)
            card(cg, 2200 - 24*flip, 850 - bob, 330, -13 - 5*flip, flip: 0)
            card(cg, 2520 + 24*flip, 850 - bob, 330, 13 + 5*flip, flip: 0)
            card(cg, 2360, 815 + bob, 370 + 40*flip, 0, flip: flip)
            FileHandle.standardOutput.write(Data(bytes: cg.data!, count: w*h*4))
        }
    }
} else {
    let w = 3840, h = 2560
    let cg = context(w, h)
    rgb(ink).setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    wave(CGFloat(w), 1900, 210, 300, yellow, 0.4)
    wave(CGFloat(w), 2150, 180, 120, pink, 2.6)
    text("Get to know\nMom and Dad", 158, NSRect(x: 830, y: 980, width: 1040, height: 500), 0xFFFFFF, .center)
    text("One question at a time", 82, NSRect(x: 830, y: 1400, width: 1040, height: 130), mint, .center)
    for (shot, cx, deg) in [("mission", 2230.0, -5.0), ("home", 2750.0, 5.0)] {
        let img = NSImage(contentsOfFile: "\(raw)/\(shot).png")!
        let pw: CGFloat = 500, ph = pw * 2868 / 1320
        cg.saveGState()
        cg.translateBy(x: cx, y: 1280); cg.rotate(by: deg * .pi / 180)
        let fr = NSRect(x: -pw/2-11, y: -ph/2-11, width: pw+22, height: ph+22)
        cg.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: NSColor.black.withAlphaComponent(0.45).cgColor)
        rgb(0x0B0B0D).setFill(); NSBezierPath(roundedRect: fr, xRadius: 76, yRadius: 76).fill()
        cg.setShadow(offset: .zero, blur: 0, color: nil)
        NSGraphicsContext.current!.saveGraphicsState()
        NSBezierPath(roundedRect: fr.insetBy(dx: 11, dy: 11), xRadius: 66, yRadius: 66).addClip()
        img.draw(in: fr.insetBy(dx: 11, dy: 11), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.current!.restoreGraphicsState()
        rgb(0x000000).setFill(); NSBezierPath(roundedRect: NSRect(x: -75, y: -ph/2+16, width: 150, height: 44), xRadius: 22, yRadius: 22).fill()
        cg.restoreGState()
    }
    try! NSBitmapImageRep(cgImage: cg.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[4]))
}
