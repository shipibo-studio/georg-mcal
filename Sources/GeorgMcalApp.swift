import AppKit
import OSLog

/// AppKit rather than a SwiftUI `App`: the only thing always on screen is a menu bar
/// image, and SwiftUI is not needed until the popover opens.
@main
@MainActor
final class GeorgMcalApp: NSObject, NSApplicationDelegate {

    private static let shared = GeorgMcalApp()
    private var statusItem: StatusItemController?

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AgendaModel(source: Self.source, preferences: Preferences(defaults: .standard))
        statusItem = StatusItemController(model: model)
        model.start()
        #if DEBUG
        DemoSnapshots.renderIfAsked(model: model)
        #endif
    }

    /// Opening the app again, from Finder or Spotlight, shows what it has to show.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusItem?.openPopover()
        return false
    }

    private static var source: MeetingSource {
        #if DEBUG
        if CommandLine.arguments.contains("--demo") { return DemoCalendar() }
        #endif
        return CalendarStore()
    }

    /// A font that fails to register would fall back to the system face without a word,
    /// so the failure is logged and stops a debug build.
    static func registerFonts() {
        let missing = GeorgFonts.register()
        guard !missing.isEmpty else { return }
        Logger(subsystem: "cc.dasgeorg.calendar", category: "fonts")
            .error("Could not register bundled fonts: \(missing.joined(separator: ", "), privacy: .public)")
        assertionFailure("Missing bundled fonts: \(missing)")
    }
}
