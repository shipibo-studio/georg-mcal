#if DEBUG
import AppKit
import SwiftUI

/// Invented meetings around the current time, for `make demo`: the whole app without a
/// calendar permission, and screenshots without anyone's agenda in them.
struct DemoCalendar: MeetingSource {
    let access = CalendarStore.Access.granted
    func requestAccess() async -> CalendarStore.Access { .granted }

    func calendars() async -> [CalendarSource] {
        [CalendarSource(id: "work", title: "Work"), CalendarSource(id: "home", title: "Home")]
    }

    func meetings(in interval: DateInterval, hiding hidden: Set<String>) async -> [Meeting] {
        let now = Date.now
        let call = URL(string: "https://meet.google.com/abc-defg-hij")
        let work = GeorgTokens.RGBA(0x1badf8), home = GeorgTokens.RGBA(0xcc73e1)
        func meeting(_ title: String, in minutes: Double, for length: Double, _ color: GeorgTokens.RGBA, _ call: URL? = nil) -> Meeting {
            let start = now.addingTimeInterval(minutes * 60)
            return Meeting(id: title + "\(minutes)", title: title, start: start, end: start + length * 60,
                           calendarColor: color, videoCall: call, calendarLink: nil)
        }
        let day = 24.0 * 60
        return [
            meeting("Daily", in: -120, for: 15, work, call),
            meeting("Design review with the whole product team", in: 7.5, for: 45, work, call),
            meeting("Dentist", in: 95, for: 30, home),
            meeting("Planning", in: day * 2, for: 60, work, call),
            meeting("Retro", in: day * 5, for: 60, work),
            meeting("1:1", in: -day * 3, for: 30, work),
        ]
        .filter { $0.end > interval.start && $0.start < interval.end }
        .sortedWithoutDuplicates()
    }
}

/// `--snapshots`: renders the popover and every menu bar state, light and dark, into the
/// app's temporary folder, prints where, and quits.
@MainActor
enum DemoSnapshots {
    static func renderIfAsked(model: AgendaModel) {
        guard CommandLine.arguments.contains("--snapshots") else { return }
        GeorgMcalApp.registerFonts()
        model.popoverWillOpen()
        Task {
            // Long enough for the invented meetings to load.
            try? await Task.sleep(for: .seconds(1))
            let folder = FileManager.default.temporaryDirectory
            for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                popover(model, NSAppearance(named: appearance), to: folder.appending(path: "popover-\(name).png"))
            }
            let meeting = model.today.last!
            for (name, state) in [("free", MeetingIndicator.free), ("today", .today(meeting)),
                                  ("soon", .soon(meeting, minutes: 8)), ("now", .now(meeting))] {
                write(StatusIcon.image(for: state), to: folder.appending(path: "status-\(name).png"))
            }
            print(folder.path())
            NSApp.terminate(nil)
        }
    }

    private static func popover(_ model: AgendaModel, _ appearance: NSAppearance?, to url: URL) {
        let view = NSHostingView(rootView: AgendaView(model: model, openCalendar: { _ in }, openLink: { _ in }, showMenu: {})
            .environment(\.georgAccent, GeorgAccentColors(SharedAppearance().accent)))
        let window = NSWindow(contentRect: .init(origin: .init(x: -5000, y: -5000), size: view.fittingSize),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = view
        window.orderFrontRegardless()
        RunLoop.main.run(until: .now + 0.3)
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }

    private static func write(_ image: NSImage, to url: URL) {
        let scale: CGFloat = 4
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(image.size.width * scale), pixelsHigh: Int(image.size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = image.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: image.size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
