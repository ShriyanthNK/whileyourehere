import SwiftUI

extension View {
    /// A background whose curve matches the rounded shape around it: that radius minus the gap.
    /// The parent marks itself with `.containerShape(.rect(cornerRadius: outer))`.
    @ViewBuilder func nestedBackground(_ color: Color, outer: CGFloat, gap: CGFloat) -> some View {
        let inner = max(outer - gap, 0)
        if #available(iOS 26, *) {
            background(color, in: ConcentricRectangle(corners: .concentric(minimum: .fixed(inner)), isUniform: true))
        } else {
            background(color, in: .rect(cornerRadius: inner))
        }
    }
}
