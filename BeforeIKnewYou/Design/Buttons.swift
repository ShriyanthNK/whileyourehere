import SwiftUI

/// Chunky button with a solid darker edge that sinks 4 points when pressed.
struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color
    var text: Color
    var radius: CGFloat
    var minHeight: CGFloat
    var ring: Color = .clear

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(text)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(fill, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(ring, lineWidth: 2) }
            .background(alignment: .center) {
                RoundedRectangle(cornerRadius: radius)
                    .fill(Color(hex: 0x141428, opacity: 0.2))
                    .offset(y: configuration.isPressed ? 1 : 5)
            }
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .contentShape(.rect(cornerRadius: radius))
    }
}

struct BigButton: View {
    let title: String
    var fill: Color = .ink
    var text: Color = .white
    var height: CGFloat = 64
    var size: CGFloat = 19
    var font: Font?
    var ring: Color = .clear
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).font(font ?? .body(size, heavy: true)) }
            .buttonStyle(ChunkyButtonStyle(fill: fill, text: text, radius: height / 2, minHeight: height, ring: ring))
            .accessibilityIdentifier(title)
    }
}

/// A choice that isn't the next step: flat and outlined, so the big button stays the only one that stands out.
struct QuietButton: View {
    let title: String
    var color: Color = .ink
    var fill: Color = .clear
    var height: CGFloat = 52
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.body(17, heavy: true)).foregroundStyle(color)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(fill, in: .capsule)
                .overlay { Capsule().strokeBorder(color.opacity(0.55), lineWidth: 2) }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(title)
    }
}

/// A quiet text link under the main button.
struct LinkButton: View {
    let title: String
    var color: Color = .ink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.body(17, heavy: true)).foregroundStyle(color)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(title)
    }
}

/// The white circle with a back arrow or a cross.
struct CircleButton: View {
    enum Kind { case back, close }
    let kind: Kind
    var label: String
    var color: Color = .ink
    var fill: Color = .white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: kind == .back ? "chevron.left" : "xmark")
                .font(.headline.weight(.black))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(color)
                .frame(width: 46, height: 46)
                .background(fill, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(label)
    }
}

/// The switch used for couple cards and reminders.
struct SwitchRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: 12) {
                Text(title).font(.body(16, heavy: true)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Capsule().fill(Color(hex: isOn ? 0x1F7F72 : 0x7D8F90))
                    .frame(width: 54, height: 32)
                    .overlay {
                        Circle().fill(.white).frame(width: 24, height: 24).offset(x: isOn ? 11 : -11)
                    }
                    .contentShape(.rect)
                    // It can be slid as well as tapped.
                    .highPriorityGesture(DragGesture(minimumDistance: 6).onEnded { drag in
                        let wanted = drag.translation.width > 0
                        if wanted != isOn { isOn = wanted }
                    })
                    .animation(.glide, value: isOn)
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityRepresentation { Toggle(title, isOn: $isOn) }
        .accessibilityIdentifier(title)
    }
}
