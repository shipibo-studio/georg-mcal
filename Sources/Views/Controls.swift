import SwiftUI

/// A borderless button that is only an icon, with its name for VoiceOver and the pointer.
struct IconButton: View {
    let symbol: String
    let label: LocalizedStringKey
    let action: () -> Void

    static let side: CGFloat = 26

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Georg.text2)
                .frame(width: Self.side, height: Self.side)
                .hoverFill()
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(Text(label))
    }
}

extension View {
    /// `--bg-hover` under the pointer, and a hit area that covers the whole shape.
    func hoverFill(isEnabled: Bool = true) -> some View {
        modifier(HoverFill(isEnabled: isEnabled))
    }
}

private struct HoverFill: ViewModifier {
    let isEnabled: Bool

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: GeorgTokens.Radius.medium)
        content
            .background(shape.fill(isHovered && isEnabled ? Georg.bgHover : .clear))
            .contentShape(shape)
            .onHover { isHovered = $0 }
            .animation(reduceMotion ? nil : Georg.hover, value: isHovered)
    }
}
