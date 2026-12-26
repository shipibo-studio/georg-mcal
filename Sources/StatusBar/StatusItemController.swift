import AppKit
import SwiftUI

/// The menu bar item: its image, the popover on click and the menu on right click.
@MainActor
final class StatusItemController: NSObject, NSPopoverDelegate {

    private let model: AgendaModel
    private let item: NSStatusItem
    private var popover: NSPopover?
    private var fallbackAnchor: NSWindow?

    /// Names the key AppKit keeps the item's place under.
    private static let autosaveName = "main"

    /// Where the item goes the first time, in points from the right end of the menu bar:
    /// beside the system's own icons.
    private static let firstPosition = 230.0

    init(model: AgendaModel) {
        self.model = model
        // Without a place of its own, a new item goes to the far left, which is behind the
        // notch or folded away by an app that hides menu bar items: the app looks like it
        // did not open. Registered, not set, so the place the reader gives it with ⌘-drag
        // always wins.
        UserDefaults.standard.register(
            defaults: ["NSStatusItem Preferred Position \(Self.autosaveName)": Self.firstPosition]
        )
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        item.autosaveName = Self.autosaveName
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        model.onIndicatorChange = { [weak self] in self?.show($0) }
        show(model.indicator)
    }

    private func show(_ indicator: MeetingIndicator) {
        let summary = Self.summary(of: indicator)
        item.button?.image = StatusIcon.image(for: indicator)
        item.button?.toolTip = summary
        item.button?.setAccessibilityLabel(summary)
    }

    private static func summary(of indicator: MeetingIndicator) -> String {
        switch indicator {
        case .free:
            return String(localized: "No more meetings today")
        case .today(let next) where next.isUnderway(at: .now):
            return String(localized: "\(next.title), until \(next.end.formatted(date: .omitted, time: .shortened))")
        case .today(let next), .soon(let next, _):
            return String(localized: "\(next.title), at \(next.start.formatted(date: .omitted, time: .shortened))")
        case .now(let meeting):
            return String(localized: "\(meeting.title), starting now")
        }
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            guard let button = item.button else { return }
            closePopover()
            AppMenu(model: model).popUp(in: button, at: NSPoint(x: 0, y: button.bounds.maxY + 5))
        } else if popover?.isShown == true {
            closePopover()
        } else {
            openPopover()
        }
    }

    // MARK: - Popover

    /// Built on every opening and dropped on closing, so that SwiftUI's views, their
    /// layers and the month's data exist only while someone is looking at them.
    func openPopover() {
        guard popover == nil, let anchor = anchorView() else { return }
        GeorgMcalApp.registerFonts()
        model.popoverWillOpen()

        let appearance = SharedAppearance()
        let root = AgendaView(
            model: model,
            openCalendar: { [weak self] day in self?.leave { CalendarApp.open(at: day) } },
            openLink: { [weak self] url in self?.leave { NSWorkspace.shared.open(url) } },
            showMenu: { [weak self] in self?.showMenuInPopover() }
        )
        .environment(\.georgAccent, GeorgAccentColors(appearance.accent))

        let host = NSHostingController(rootView: root)
        host.sizingOptions = .preferredContentSize
        let popover = NSPopover()
        popover.contentViewController = host
        popover.behavior = .transient
        popover.appearance = appearance.theme.nsAppearance
        popover.delegate = self
        self.popover = popover

        // An accessory app is never active on its own, and an inactive popover takes no
        // keys: Esc, the arrows and VoiceOver depend on this.
        NSApp.activate()
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
        let window = host.view.window
        window?.makeKey()
        // No button starts out focused; Tab still reaches the first one.
        window?.makeFirstResponder(nil)
    }

    /// The menu bar button, or a point under the right end of the menu bar when the
    /// button is not on any screen: behind the notch, or folded away by an app that
    /// hides menu bar items. A popover anchored to it would open in a corner.
    private func anchorView() -> NSView? {
        if let button = item.button, button.window?.screen != nil { return button }
        guard let area = NSScreen.main?.visibleFrame else { return nil }
        let window = NSWindow(
            contentRect: NSRect(x: area.maxX - AgendaView.width / 2 - 12, y: area.maxY, width: 1, height: 1),
            styleMask: .borderless, backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.backgroundColor = .clear
        window.level = .statusBar
        window.orderFrontRegardless()
        fallbackAnchor = window
        return window.contentView
    }

    func popoverDidClose(_ notification: Notification) {
        popover?.contentViewController = nil
        popover = nil
        fallbackAnchor?.close()
        fallbackAnchor = nil
        model.popoverDidClose()
    }

    private func closePopover() {
        popover?.performClose(nil)
    }

    /// Closes first, so the popover is not left behind the app that comes forward.
    private func leave(_ action: () -> Void) {
        closePopover()
        action()
    }

    private func showMenuInPopover() {
        guard let view = popover?.contentViewController?.view else { return }
        let bottom = view.isFlipped ? view.bounds.maxY - 8 : view.bounds.minY + 8
        AppMenu(model: model).popUp(in: view, at: NSPoint(x: 10, y: bottom))
    }
}

private extension SharedAppearance.Theme {
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
