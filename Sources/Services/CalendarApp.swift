import AppKit
import OSLog

/// Opens Calendar, on a given day when the reader allows it.
///
/// Calendar registers no link for a date, only for an event, so the day goes through
/// its scripting interface: the `view calendar at` command, sent as a plain Apple event
/// rather than by loading AppleScript. macOS asks the reader once. If they refuse,
/// Calendar still opens, on whichever day it was showing.
enum CalendarApp {

    static let bundleIdentifier = "com.apple.iCal"

    private static let log = Logger(subsystem: "cc.dasgeorg.calendar", category: "calendar-app")

    /// Long enough to read and answer the permission prompt, which blocks the reply.
    private static let replyTimeout: TimeInterval = 60

    @MainActor
    static func open(at day: Date? = nil) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            log.error("Calendar is not installed")
            NSSound.beep()
            return
        }
        Task {
            do {
                // An event sent to an app that is not running yet is lost.
                _ = try await NSWorkspace.shared.openApplication(at: url, configuration: .init())
            } catch {
                log.error("Could not open Calendar: \(error.localizedDescription, privacy: .public)")
                NSSound.beep()
                return
            }
            guard let day else { return }
            // Waiting for a reply blocks its thread, so it gets one outside the
            // cooperative pool.
            DispatchQueue.global(qos: .userInitiated).async { show(day) }
        }
    }

    private static func show(_ day: Date) {
        do {
            _ = try viewCalendarEvent(at: day).sendEvent(options: [.waitForReply], timeout: replyTimeout)
        } catch {
            // -1743 is the reader saying no, which is an answer and not a failure.
            log.notice("Calendar did not go to the day: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// `view calendar at <date>`, with the codes of Calendar's scripting dictionary.
    static func viewCalendarEvent(at day: Date) -> NSAppleEventDescriptor {
        let event = NSAppleEventDescriptor(
            eventClass: fourCharCode("wrbt"),
            eventID: fourCharCode("aec9"),
            targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: bundleIdentifier),
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        event.setParam(NSAppleEventDescriptor(date: day), forKeyword: fourCharCode("wtdt"))
        return event
    }

    static func fourCharCode(_ text: StaticString) -> FourCharCode {
        text.withUTF8Buffer { $0.reduce(0) { $0 << 8 | FourCharCode($1) } }
    }
}
