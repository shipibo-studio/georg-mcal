import AppKit

/// The menu bar image for each state.
///
/// Quiet states are template images, tinted by macOS like every other item. The two
/// that ask for attention are a solid capsule instead of tinted text: the menu bar takes
/// the colour of the wallpaper behind it, and only a fill of its own keeps the contrast.
/// Colour is never the only sign: the symbol and the text change too.
enum StatusIcon {

    private static let height: CGFloat = 18
    private static let padding: CGFloat = 6
    private static let spacing: CGFloat = 4
    private static let symbolSize: CGFloat = 11

    /// Dark ink on the dark theme's bright state colours, whatever the menu bar looks
    /// like. `StatusIconTests` checks the contrast.
    static let ink = GeorgTokens.bg.dark
    static let soonFill = GeorgTokens.warn.dark
    static let nowFill = GeorgTokens.danger.dark

    static func image(for indicator: MeetingIndicator) -> NSImage {
        switch indicator {
        case .free: symbol("calendar")
        case .today: symbol("calendar.badge.clock")
        case .soon(_, let minutes): capsule(text: shortMinutes(minutes), fill: soonFill)
        case .now: capsule(text: String(localized: "Now"), fill: nowFill)
        }
    }

    /// `8m`, in the reader's language.
    static func shortMinutes(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.minutes], width: .narrow))
    }

    private static func symbol(_ name: String) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) ?? NSImage()
        image.isTemplate = true
        return image
    }

    private static func capsule(text: String, fill: GeorgTokens.RGBA) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: symbolSize, weight: .semibold)
            .applying(.init(paletteColors: [ink.nsColor]))
        let symbol = NSImage(systemSymbolName: "calendar", accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) ?? NSImage()
        let label = NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: ink.nsColor,
        ])
        let labelSize = label.size()
        let width = (padding + symbol.size.width + spacing + labelSize.width + padding).rounded(.up)

        return NSImage(size: NSSize(width: width, height: height), flipped: false) { bounds in
            fill.nsColor.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: height / 2, yRadius: height / 2).fill()
            symbol.draw(at: NSPoint(x: padding, y: (height - symbol.size.height) / 2),
                        from: .zero, operation: .sourceOver, fraction: 1)
            label.draw(at: NSPoint(x: padding + symbol.size.width + spacing, y: (height - labelSize.height) / 2))
            return true
        }
    }
}
