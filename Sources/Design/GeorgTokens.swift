import Foundation

/// The georg-ds tokens Georg mcal uses, with georg-ds's own names.
///
/// The values live in `GeorgTokens+Generated.swift`, written by `make tokens` from the
/// `tokens.json` of a pinned georg-ds release (`Tools/georg-ds/tokens.json`). Nothing in
/// that file is typed by hand, and a test checks it still matches the JSON. This file
/// holds the types and the contrast arithmetic, so the tests can check WCAG AA without
/// a UI.
enum GeorgTokens {

    // MARK: - Types

    /// sRGB, 0–1 per channel.
    struct RGBA: Hashable, Sendable {
        var red: Double
        var green: Double
        var blue: Double
        var alpha: Double

        init(_ hex: UInt32, alpha: Double = 1) {
            red = Double((hex >> 16) & 0xff) / 255
            green = Double((hex >> 8) & 0xff) / 255
            blue = Double(hex & 0xff) / 255
            self.alpha = alpha
        }

        /// `0xrrggbbaa`, exactly as `tokens.json` writes a translucent colour.
        init(rgba hex: UInt32) {
            self.init(hex >> 8, alpha: Double(hex & 0xff) / 255)
        }

        init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
            self.red = red
            self.green = green
            self.blue = blue
            self.alpha = alpha
        }

        /// `#rrggbb` or `#rrggbbaa`, the two forms `tokens.json` uses.
        init?(hex text: String) {
            let digits = text.hasPrefix("#") ? String(text.dropFirst()) : text
            guard digits.count == 6 || digits.count == 8, let value = UInt64(digits, radix: 16) else { return nil }
            let rgb = digits.count == 8 ? value >> 8 : value
            let alpha = digits.count == 8 ? Double(value & 0xff) / 255 : 1
            self.init(UInt32(rgb), alpha: alpha)
        }
    }

    /// One token in both themes.
    struct Pair: Hashable, Sendable {
        var light: RGBA
        var dark: RGBA

        func value(isDark: Bool) -> RGBA { isDark ? dark : light }
    }

    /// One layer of a CSS box shadow, in points.
    struct ShadowLayer: Hashable, Sendable {
        var x: Double
        var y: Double
        var blur: Double
        var spread: Double
        var color: RGBA
    }

    /// A shadow in both themes. Their geometry differs, not only their colour: the
    /// dark accent glow is a halo, the light one a drop.
    struct ShadowPair: Hashable, Sendable {
        var light: [ShadowLayer]
        var dark: [ShadowLayer]

        func value(isDark: Bool) -> [ShadowLayer] { isDark ? dark : light }

        static let none = ShadowPair(light: [], dark: [])
    }

    /// The reader picks one; purple is the default and the brand's own. Every value of
    /// an accent comes from `tokens.json`, in the generated file.
    enum Accent: String, CaseIterable, Identifiable, Sendable {
        case purple, fuchsia, green, blue, orange

        var id: String { rawValue }
    }

    // MARK: - Contrast

    /// WCAG 2 contrast ratio between two opaque colors.
    static func contrast(_ first: RGBA, _ second: RGBA) -> Double {
        let lighter = max(luminance(first), luminance(second))
        let darker = min(luminance(first), luminance(second))
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// A translucent color as it renders over an opaque one.
    static func composite(_ top: RGBA, over bottom: RGBA) -> RGBA {
        let alpha = top.alpha
        return RGBA(
            red: top.red * alpha + bottom.red * (1 - alpha),
            green: top.green * alpha + bottom.green * (1 - alpha),
            blue: top.blue * alpha + bottom.blue * (1 - alpha)
        )
    }

    private static func luminance(_ color: RGBA) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
    }
}
