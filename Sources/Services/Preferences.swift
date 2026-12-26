import Foundation

/// The reader's choices for this app. Theme and accent are the family's, see
/// `SharedAppearance`.
struct Preferences {
    static let leadMinuteChoices = [5, 10, 15, 30]
    static let defaultLeadMinutes = 10

    private static let leadKey = "leadMinutes"
    private static let hiddenKey = "hiddenCalendars"

    let defaults: UserDefaults

    /// How long before a meeting the menu bar changes colour. A stored value outside
    /// the choices falls back to the default.
    var leadMinutes: Int {
        get {
            let stored = defaults.integer(forKey: Self.leadKey)
            return Self.leadMinuteChoices.contains(stored) ? stored : Self.defaultLeadMinutes
        }
        nonmutating set { defaults.set(newValue, forKey: Self.leadKey) }
    }

    /// Hidden rather than shown, so a calendar added later appears on its own.
    var hiddenCalendars: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.hiddenKey) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.hiddenKey) }
    }
}
