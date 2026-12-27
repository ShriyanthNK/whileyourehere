import SwiftUI

/// "Pick a place for {Name}". Nothing changes until the button is tapped.
struct PlacePickerScreen: View {
    let name: String
    let back: () -> Void
    let pick: (World) -> Void
    @State private var chosen: World
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let cream = Color(hex: 0xFFF1C9)
    private let navy = Color(hex: 0x1B2440)

    init(name: String, current: World, back: @escaping () -> Void, pick: @escaping (World) -> Void) {
        self.name = name
        self.back = back
        self.pick = pick
        _chosen = State(initialValue: current)
    }

    var body: some View {
        Page(background: cream, ink: navy) {
            HStack {
                CircleButton(kind: .back, label: "Back", color: navy, action: back)
                Spacer()
            }
            Heading(text: "Pick a place for \(name)", size: 32, centered: true)
            BodyText(text: "Everything you find out goes up here.", centered: true).padding(.top, 6)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 11),
                                     count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 11) {
                ForEach(World.allCases, id: \.self) { place in
                    tile(place).popIn(Double(World.allCases.firstIndex(of: place) ?? 0) * 0.04, from: .deal)
                }
            }
            .padding(.top, 14)
            Spacer(minLength: 12)
        } footer: {
            BigButton(title: "\(name)’s \(chosen.placeName) it is", fill: navy, height: 60) { pick(chosen) }
                .accessibilityIdentifier("place done")
        }
    }

    private func tile(_ place: World) -> some View {
        let theme = place.theme
        let selected = place == chosen
        return Button {
            chosen = place
            Haptics.select()
        } label: {
            VStack(spacing: 5) {
                Art(name: theme.art, width: 108, height: 72)
                Text("The \(place.placeName)").font(.head(18)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(theme.pickerText)
            .padding(.vertical, 12).padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 130)
            .background(theme.pickerFill, in: .rect(cornerRadius: 24))
            .overlay { if selected { RoundedRectangle(cornerRadius: 24).strokeBorder(navy, lineWidth: 6) } }
            .overlay(alignment: .topTrailing) {
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .black)).foregroundStyle(.white)
                        .frame(width: 28, height: 28).background(navy, in: .circle)
                        // A ring keeps it visible on the navy tiles.
                        .overlay { Circle().strokeBorder(.white, lineWidth: 2) }
                        .padding(8)
                }
            }
            .contentShape(.rect(cornerRadius: 24))
            .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.4), value: selected)
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("The \(place.placeName)")
    }
}
