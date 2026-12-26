import Testing

/// WCAG AA for every pair of colours Georg mcal draws, in both themes. georg-ds tests
/// its own; a new pair here gets a new line.
struct ContrastTests {

    private typealias T = GeorgTokens

    private static let text = 4.5
    private static let graphics = 3.0

    private static func expect(
        _ front: T.Pair, on fill: T.Pair? = nil, over surface: T.Pair, atLeast minimum: Double = text, _ label: String
    ) {
        for isDark in [false, true] {
            var back = surface.value(isDark: isDark)
            if let fill { back = T.composite(fill.value(isDark: isDark), over: back) }
            let ratio = T.contrast(front.value(isDark: isDark), back)
            #expect(ratio >= minimum, "\(label) \(isDark ? "dark" : "light"): \(ratio)")
        }
    }

    /// Rows and days fill with `--bg-hover` under the pointer.
    @Test func textIsReadableAtRestAndUnderThePointer() {
        for surface in [T.bgElev, T.bgHover] {
            Self.expect(T.text, over: surface, "text")
            Self.expect(T.text2, over: surface, "text-2")
            Self.expect(T.text3, over: surface, "text-3")
            Self.expect(T.warn, over: surface, "in 8m")
            Self.expect(T.danger, over: surface, "Now")
        }
    }

    @Test(arguments: GeorgTokens.Accent.allCases)
    func accentsAreReadable(_ accent: GeorgTokens.Accent) {
        Self.expect(accent.onAccent, over: accent.accent, "today, \(accent)")
        Self.expect(accent.accent, on: accent.soft, over: T.bgElev, "Join, \(accent)")
        Self.expect(accent.accent, over: T.bgHover, atLeast: Self.graphics, "day mark, \(accent)")
    }

    @Test func menuBarCapsulesAreReadable() {
        #expect(T.contrast(StatusIcon.ink, StatusIcon.soonFill) >= Self.text)
        #expect(T.contrast(StatusIcon.ink, StatusIcon.nowFill) >= Self.text)
    }
}
