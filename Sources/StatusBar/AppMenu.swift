import AppKit
import OSLog
import ServiceManagement

/// The app's options, in one native menu: there are too few to deserve a window. Built
/// each time it opens, so every check mark is current.
@MainActor
struct AppMenu {
    let model: AgendaModel

    func popUp(in view: NSView, at point: NSPoint) {
        build().popUp(positioning: nil, at: point, in: view)
    }

    private func build() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(ActionItem(String(localized: "Open Calendar")) { CalendarApp.open() })
        menu.addItem(.separator())
        menu.addItem(submenu(String(localized: "Highlight before"), items: leadItems))
        if !model.calendars.isEmpty {
            menu.addItem(submenu(String(localized: "Calendars"), items: calendarItems))
        }
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Georg mcal \(Self.version)", action: nil, keyEquivalent: "")
        menu.addItem(ActionItem(String(localized: "Quit"), key: "q") { NSApp.terminate(nil) })
        return menu
    }

    private var leadItems: [NSMenuItem] {
        let current = model.preferences.leadMinutes
        return Preferences.leadMinuteChoices.map { minutes in
            let title = Duration.seconds(minutes * 60).formatted(.units(allowed: [.minutes], width: .wide))
            return ActionItem(title, isOn: minutes == current) { model.setLeadMinutes(minutes) }
        }
    }

    private var calendarItems: [NSMenuItem] {
        let hidden = model.preferences.hiddenCalendars
        return model.calendars.map { calendar in
            ActionItem(calendar.title, isOn: !hidden.contains(calendar.id)) { model.toggleCalendar(calendar.id) }
        }
    }

    private var loginItem: NSMenuItem {
        let isOn = SMAppService.mainApp.status == .enabled
        return ActionItem(String(localized: "Open at login"), isOn: isOn) {
            do {
                if isOn { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
            } catch {
                Logger(subsystem: "cc.dasgeorg.calendar", category: "login-item")
                    .error("Could not change the login item: \(error.localizedDescription, privacy: .public)")
                NSSound.beep()
            }
            // Turned off in System Settings, only the reader can turn it back on there.
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        }
    }

    private func submenu(_ title: String, items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu()
        items.forEach(menu.addItem)
        parent.submenu = menu
        return parent
    }

    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
}

/// A menu item that runs a closure.
private final class ActionItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, key: String = "", isOn: Bool = false, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: key)
        target = self
        state = isOn ? .on : .off
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("not used from a nib") }

    @objc private func run() { handler() }
}
