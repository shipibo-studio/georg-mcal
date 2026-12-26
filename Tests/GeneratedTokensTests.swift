import Foundation
import Testing

/// `GeorgTokens+Generated.swift` is written by `make tokens` and never by hand. This
/// reads the pinned `tokens.json` itself and checks every colour the app uses, so a
/// hand edit — or a JSON refreshed without regenerating — fails here.
struct GeneratedTokensTests {

    private typealias T = GeorgTokens

    nonisolated(unsafe) private static let json: [String: Any] = {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Tools/georg-ds/tokens.json")
        guard
            let data = try? Data(contentsOf: url),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [:] }
        return object
    }()

    private static func color(_ token: String, theme: String, accent: String? = nil) -> T.RGBA? {
        let scope: [String: Any]?
        if let accent {
            scope = ((json["accents"] as? [String: Any])?[accent] as? [String: Any])?[theme] as? [String: Any]
        } else {
            scope = (json["themes"] as? [String: Any])?[theme] as? [String: Any]
        }
        return (scope?[token] as? String).flatMap(T.RGBA.init(hex:))
    }

    private static func expectMatches(_ pair: T.Pair, _ token: String, accent: String? = nil) {
        #expect(color(token, theme: "light", accent: accent) == pair.light, "\(token) light \(accent ?? "")")
        #expect(color(token, theme: "dark", accent: accent) == pair.dark, "\(token) dark \(accent ?? "")")
    }

    @Test func versionMatches() {
        #expect(Self.json["version"] as? String == T.version)
    }

    @Test func themeColoursMatch() {
        let colours: [(T.Pair, String)] = [
            (T.bg, "--bg"), (T.bgElev, "--bg-elev"), (T.bgSunken, "--bg-sunken"), (T.bgHover, "--bg-hover"),
            (T.border, "--border"), (T.borderStrong, "--border-strong"),
            (T.text, "--text"), (T.text2, "--text-2"), (T.text3, "--text-3"),
            (T.success, "--success"), (T.successSoft, "--success-soft"),
            (T.warn, "--warn"), (T.warnSoft, "--warn-soft"),
            (T.danger, "--danger"), (T.dangerSoft, "--danger-soft"),
        ]
        for (pair, token) in colours { Self.expectMatches(pair, token) }
    }

    @Test(arguments: GeorgTokens.Accent.allCases)
    func accentColoursMatch(_ accent: GeorgTokens.Accent) {
        let colours: [(T.Pair, String)] = [
            (accent.accent, "--accent"), (accent.accent2, "--accent-2"), (accent.soft, "--accent-soft"),
            (accent.ring, "--accent-ring"), (accent.glowColor, "--accent-glow-color"), (accent.onAccent, "--on-accent"),
        ]
        for (pair, token) in colours { Self.expectMatches(pair, token, accent: accent.rawValue) }
    }
}
