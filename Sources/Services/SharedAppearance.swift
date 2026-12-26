import Foundation

/// Theme and accent, shared by every georg desktop app through the
/// `cc.dasgeorg.shared` defaults suite (`../georg-ds/docs/native.md`).
///
/// Read each time the popover opens and never written: the reader changes them in
/// Georg port or Georg use. Nothing watches the suite, because a closed popover has
/// nothing to repaint.
struct SharedAppearance: Equatable {

    enum Theme: String {
        case system, light, dark
    }

    static let suite = "cc.dasgeorg.shared"

    let theme: Theme
    let accent: GeorgTokens.Accent

    /// An unknown stored value falls back to the default, as georg-ds's script does.
    init(defaults: UserDefaults? = UserDefaults(suiteName: suite)) {
        theme = defaults?.string(forKey: "georg-theme").flatMap(Theme.init) ?? .system
        accent = defaults?.string(forKey: "georg-accent").flatMap(GeorgTokens.Accent.init) ?? .purple
    }
}
