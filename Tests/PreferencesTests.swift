import Foundation
import Testing

struct PreferencesTests {

    private func scratch(_ body: (UserDefaults) -> Void) {
        let name = "cc.dasgeorg.calendar.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func leadTimeStaysWithinTheChoices() {
        scratch { defaults in
            let preferences = Preferences(defaults: defaults)
            #expect(preferences.leadMinutes == Preferences.defaultLeadMinutes)
            preferences.leadMinutes = 30
            #expect(preferences.leadMinutes == 30)
            defaults.set(-5, forKey: "leadMinutes")
            #expect(preferences.leadMinutes == Preferences.defaultLeadMinutes)
        }
    }

    @Test func remembersHiddenCalendars() {
        scratch { defaults in
            Preferences(defaults: defaults).hiddenCalendars = ["b", "a"]
            #expect(Preferences(defaults: defaults).hiddenCalendars == ["a", "b"])
        }
    }

    @Test func unknownAppearanceFallsBack() {
        scratch { defaults in
            #expect(SharedAppearance(defaults: defaults).accent == .purple)
            defaults.set("blue", forKey: "georg-accent")
            defaults.set("sepia", forKey: "georg-theme")
            #expect(SharedAppearance(defaults: defaults).accent == .blue)
            #expect(SharedAppearance(defaults: defaults).theme == .system)
        }
    }
}
