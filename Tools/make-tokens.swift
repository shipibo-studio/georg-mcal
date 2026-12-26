// Writes Sources/Design/GeorgTokens+Generated.swift from a georg-ds tokens.json.
//
// Usage: swift Tools/make-tokens.swift <tokens.json> <output.swift>
//
// The mapping below is explicit: every token Georg mcal uses is named here once, so a
// token georg-ds renames or drops fails this script instead of quietly disappearing.

import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("make-tokens: \(message)\n".utf8))
    exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else { fail("usage: make-tokens.swift <tokens.json> <output.swift>") }

guard
    let data = FileManager.default.contents(atPath: arguments[1]),
    let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
    let version = root["version"] as? String,
    let themes = root["themes"] as? [String: [String: Any]],
    let light = themes["light"], let dark = themes["dark"],
    let accents = root["accents"] as? [String: [String: [String: Any]]]
else { fail("\(arguments[1]) is not a georg-ds tokens.json") }

// The version is the only free text that reaches the generated Swift, inside a string
// literal: anything but a plain semantic version could close the literal and inject
// code, so it is checked rather than escaped.
guard version.range(of: #"^[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil else {
    fail("version \(version) is not x.y.z")
}

// MARK: - Mapping

/// Colours that do not depend on the accent: Swift name → token.
let colors: [(String, String)] = [
    ("bg", "--bg"), ("bgElev", "--bg-elev"), ("bgSunken", "--bg-sunken"), ("bgHover", "--bg-hover"),
    ("border", "--border"), ("borderStrong", "--border-strong"),
    ("text", "--text"), ("text2", "--text-2"), ("text3", "--text-3"),
    ("success", "--success"), ("successSoft", "--success-soft"),
    ("warn", "--warn"), ("warnSoft", "--warn-soft"),
    ("danger", "--danger"), ("dangerSoft", "--danger-soft"),
]

/// Colours each accent overrides.
let accentColors: [(String, String)] = [
    ("accent", "--accent"), ("accent2", "--accent-2"), ("soft", "--accent-soft"),
    ("ring", "--accent-ring"), ("glowColor", "--accent-glow-color"), ("onAccent", "--on-accent"),
]

let accentNames = ["purple", "fuchsia", "green", "blue", "orange"]

let textSizes: [(String, String)] = [
    ("xs", "--text-xs"), ("sm", "--text-sm"), ("base", "--text-base"), ("md", "--text-md"),
    ("lg", "--text-lg"), ("xl", "--text-xl"), ("xxl", "--text-2xl"),
]

let radii: [(String, String)] = [("small", "--r-1"), ("medium", "--r-2"), ("large", "--r-3")]

let iconSizes: [(String, String)] = [("small", "--icon-sm"), ("regular", "--icon"), ("large", "--icon-lg")]

/// Durations, converted from milliseconds to seconds.
let durations: [(String, String)] = [("hover", "--dur-1"), ("appear", "--dur-2"), ("movement", "--dur-3")]

let easings: [(String, String)] = [("easeOut", "--ease-out"), ("easeSpring", "--ease-spring")]

let shadows: [(String, String)] = [("shadow1", "--shadow-1"), ("shadow2", "--shadow-2"), ("shadow3", "--shadow-3")]

// MARK: - Formatting

func value(_ token: String, in theme: [String: Any], _ where: String) -> Any {
    guard let value = theme[token] else { fail("\(token) missing from \(`where`)") }
    return value
}

func rgba(_ any: Any, _ token: String) -> String {
    guard let hex = any as? String else { fail("\(token) is not a colour") }
    let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
    guard digits.count == 6 || digits.count == 8, UInt64(digits, radix: 16) != nil else { fail("\(token) = \(hex)") }
    // Eight digits stay eight digits: rounding the alpha to a decimal would drift
    // from the source by up to half a percent.
    return digits.count == 6 ? "RGBA(0x\(digits.lowercased()))" : "RGBA(rgba: 0x\(digits.lowercased()))"
}

/// Shortest decimal that round-trips, so the file stays readable.
func number(_ value: Double) -> String {
    let rounded = (value * 1000).rounded() / 1000
    var text = String(format: "%.3f", rounded)
    while text.hasSuffix("0") { text.removeLast() }
    if text.hasSuffix(".") { text.removeLast() }
    return text
}

func double(_ any: Any, _ token: String) -> Double {
    guard let number = any as? NSNumber else { fail("\(token) is not a number") }
    return number.doubleValue
}

func pair(_ token: String, light: [String: Any], dark: [String: Any], _ where: String) -> String {
    "GeorgTokens.Pair(light: \(rgba(value(token, in: light, "\(`where`).light"), token)), dark: \(rgba(value(token, in: dark, "\(`where`).dark"), token)))"
}

func layers(_ any: Any, _ token: String) -> String {
    guard let list = any as? [[String: Any]] else { fail("\(token) is not a shadow") }
    let items = list.map { layer -> String in
        let x = number(double(layer["x"] ?? 0, token)), y = number(double(layer["y"] ?? 0, token))
        let blur = number(double(layer["blur"] ?? 0, token)), spread = number(double(layer["spread"] ?? 0, token))
        return "ShadowLayer(x: \(x), y: \(y), blur: \(blur), spread: \(spread), color: \(rgba(layer["color"] ?? "", token)))"
    }
    return "[" + items.joined(separator: ", ") + "]"
}

func shadowPair(_ token: String, light: [String: Any], dark: [String: Any], _ where: String) -> String {
    "ShadowPair(\n            light: \(layers(value(token, in: light, "\(`where`).light"), token)),\n            dark: \(layers(value(token, in: dark, "\(`where`).dark"), token))\n        )"
}

// MARK: - Output

var out = """
// Generated by Tools/make-tokens.swift from georg-ds \(version) tokens.json. Do not edit:
// run `make tokens` instead, which also refreshes Tools/georg-ds/tokens.json.

import Foundation

extension GeorgTokens {

    /// The georg-ds release these values come from.
    static let version = "\(version)"

    // MARK: Colours

"""
out += "\n"

for (name, token) in colors {
    out += "    static let \(name) = \(pair(token, light: light, dark: dark, "themes"))\n"
}

out += "\n    // MARK: Shadows\n\n"
for (name, token) in shadows {
    out += "    static let \(name) = \(shadowPair(token, light: light, dark: dark, "themes").replacingOccurrences(of: "\n        ", with: "\n    "))\n"
}

out += "\n    /// `--text-*`, in points: one CSS pixel is one point on macOS.\n    enum TextSize {\n"
for (name, token) in textSizes {
    out += "        static let \(name): Double = \(number(double(value(token, in: light, "themes.light"), token)))\n"
}
out += "    }\n\n    /// `--r-*`, in points.\n    enum Radius {\n"
for (name, token) in radii {
    out += "        static let \(name): Double = \(number(double(value(token, in: light, "themes.light"), token)))\n"
}
out += "    }\n\n    /// `--icon-*`, in points.\n    enum IconSize {\n"
for (name, token) in iconSizes {
    out += "        static let \(name): Double = \(number(double(value(token, in: light, "themes.light"), token)))\n"
}
out += "    }\n\n    /// `--dur-*` in seconds, and the easings as cubic-bezier control points.\n    enum Motion {\n"
for (name, token) in durations {
    out += "        static let \(name): Double = \(number(double(value(token, in: light, "themes.light"), token) / 1000))\n"
}
for (name, token) in easings {
    guard let points = value(token, in: light, "themes.light") as? [NSNumber], points.count == 4 else { fail("\(token) is not an easing") }
    out += "        static let \(name): (Double, Double, Double, Double) = (\(points.map { number($0.doubleValue) }.joined(separator: ", ")))\n"
}
out += "    }\n}\n\nextension GeorgTokens.Accent {\n"

for (name, token) in accentColors {
    out += "\n    var \(name): GeorgTokens.Pair {\n        switch self {\n"
    for accent in accentNames {
        guard let themesOfAccent = accents[accent], let al = themesOfAccent["light"], let ad = themesOfAccent["dark"] else { fail("accent \(accent) missing") }
        out += "        case .\(accent): \(pair(token, light: al, dark: ad, "accents.\(accent)"))\n"
    }
    out += "        }\n    }\n"
}

out += "\n    /// `--accent-glow`: ring plus light for small solid accent elements.\n    var glow: GeorgTokens.ShadowPair {\n        switch self {\n"
for accent in accentNames {
    let al = accents[accent]!["light"]!, ad = accents[accent]!["dark"]!
    out += "        case .\(accent): \(shadowPair("--accent-glow", light: al, dark: ad, "accents.\(accent)").replacingOccurrences(of: "ShadowPair(", with: "GeorgTokens.ShadowPair("))\n"
}
out += "        }\n    }\n}\n"

out = out.replacingOccurrences(of: "(light: RGBA(", with: "(light: GeorgTokens.RGBA(")
    .replacingOccurrences(of: ", dark: RGBA(", with: ", dark: GeorgTokens.RGBA(")
    .replacingOccurrences(of: "ShadowLayer(", with: "GeorgTokens.ShadowLayer(")
    .replacingOccurrences(of: "color: RGBA(", with: "color: GeorgTokens.RGBA(")

do {
    try out.write(toFile: arguments[2], atomically: true, encoding: .utf8)
} catch {
    fail("could not write \(arguments[2]): \(error)")
}
print("→ \(arguments[2]) (georg-ds \(version))")
