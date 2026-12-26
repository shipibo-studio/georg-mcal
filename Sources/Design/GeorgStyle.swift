import AppKit
import SwiftUI

// The SwiftUI side of `GeorgTokens`. Tokens govern the content of the popover —
// surfaces, text, rows, chips, buttons — while system chrome (the popover, menus,
// alerts) stays native and only takes the accent as its tint.

extension GeorgTokens.RGBA {
    var nsColor: NSColor {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

extension GeorgTokens.Pair {
    /// Resolves against the appearance it is drawn in, the way a CSS variable follows
    /// `[data-theme]`, so one value serves both themes.
    var nsColor: NSColor {
        let light = light.nsColor
        let dark = dark.nsColor
        return NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        }
    }

    var color: Color { Color(nsColor: nsColor) }
}

/// The tokens that do not depend on the reader's accent.
enum Georg {
    static let bg = GeorgTokens.bg.color
    static let bgElev = GeorgTokens.bgElev.color
    static let bgSunken = GeorgTokens.bgSunken.color
    static let bgHover = GeorgTokens.bgHover.color
    static let border = GeorgTokens.border.color
    static let borderStrong = GeorgTokens.borderStrong.color
    static let text = GeorgTokens.text.color
    static let text2 = GeorgTokens.text2.color
    static let text3 = GeorgTokens.text3.color
    static let success = GeorgTokens.success.color
    static let successSoft = GeorgTokens.successSoft.color
    static let warn = GeorgTokens.warn.color
    static let warnSoft = GeorgTokens.warnSoft.color
    static let danger = GeorgTokens.danger.color
    static let dangerSoft = GeorgTokens.dangerSoft.color

    /// `--ease-out` over `--dur-1`: hover and colour changes.
    static let hover = Animation.timingCurve(
        GeorgTokens.Motion.easeOut.0, GeorgTokens.Motion.easeOut.1,
        GeorgTokens.Motion.easeOut.2, GeorgTokens.Motion.easeOut.3,
        duration: GeorgTokens.Motion.hover
    )
}

/// The accent tokens for one accent: the reader's choice.
struct GeorgAccentColors {
    let accent: Color
    let accent2: Color
    let soft: Color
    let ring: Color
    let onAccent: Color

    init(_ accent: GeorgTokens.Accent) {
        self.accent = accent.accent.color
        accent2 = accent.accent2.color
        soft = accent.soft.color
        ring = accent.ring.color
        onAccent = accent.onAccent.color
    }
}

extension EnvironmentValues {
    @Entry var georgAccent = GeorgAccentColors(.purple)
}

extension Font {
    /// Geist, the interface face. Sizes are `GeorgTokens.TextSize`.
    static func georg(_ size: Double, weight: Font.Weight = .regular) -> Font {
        .custom(GeorgFonts.text, fixedSize: size).weight(weight)
    }

    /// Geist Mono, for data: times.
    static func georgMono(_ size: Double, weight: Font.Weight = .regular) -> Font {
        .custom(GeorgFonts.mono, fixedSize: size).weight(weight)
    }
}
