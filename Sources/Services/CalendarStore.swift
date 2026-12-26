import AppKit
import EventKit

/// A calendar the reader can show or hide.
struct CalendarSource: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
}

/// The only place that touches EventKit, and it only ever reads.
///
/// An actor, so a query never holds up the main thread.
actor CalendarStore {

    enum Access: Sendable {
        case undetermined, granted, denied
    }

    /// Longest title the interface gets. The rest would be cut by the row anyway.
    static let maxTitleLength = 120

    private let store = EKEventStore()

    nonisolated static var access: Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .undetermined
        // Write-only cannot read a single event, so it is as good as none.
        default: .denied
        }
    }

    func requestAccess() async -> Access {
        // An error here is a refusal by another name: the status says which.
        _ = try? await store.requestFullAccessToEvents()
        // A store created before the answer keeps seeing an empty calendar.
        store.reset()
        return Self.access
    }

    func calendars() -> [CalendarSource] {
        store.calendars(for: .event)
            .map { CalendarSource(id: $0.calendarIdentifier, title: Self.title($0.title)) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// The meetings that touch `interval`: timed events, neither cancelled nor declined.
    func meetings(in interval: DateInterval, hiding hidden: Set<String>) -> [Meeting] {
        let calendars = store.calendars(for: .event).filter { !hidden.contains($0.calendarIdentifier) }
        // An empty list would mean "every calendar" to EventKit.
        guard !calendars.isEmpty else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        return store.events(matching: predicate)
            .filter { !$0.isAllDay && $0.status != .canceled && !Self.isDeclined($0) }
            .compactMap(Self.meeting)
            .sortedWithoutDuplicates()
    }

    private static func isDeclined(_ event: EKEvent) -> Bool {
        event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
    }

    private static func meeting(_ event: EKEvent) -> Meeting? {
        guard let start = event.startDate, let end = event.endDate, let id = event.calendarItemIdentifier as String?
        else { return nil }
        return Meeting(
            id: "\(id)/\(start.timeIntervalSinceReferenceDate)",
            title: title(event.title),
            start: start,
            end: max(start, end),
            calendarColor: color(event.calendar?.cgColor),
            videoCall: VideoCallLink.find(url: event.url, location: event.location, notes: event.notes),
            calendarLink: CalendarLink.event(id: id, occurrence: event.hasRecurrenceRules ? start : nil)
        )
    }

    /// Invitations come from other people: see `UntrustedText`.
    private static func title(_ text: String?) -> String {
        text.flatMap { UntrustedText.sanitized($0, maxLength: maxTitleLength) } ?? String(localized: "Untitled")
    }

    private static func color(_ color: CGColor?) -> GeorgTokens.RGBA {
        guard let color = color.flatMap(NSColor.init(cgColor:))?.usingColorSpace(.sRGB) else {
            return GeorgTokens.text3.light
        }
        return GeorgTokens.RGBA(
            red: color.redComponent, green: color.greenComponent, blue: color.blueComponent, alpha: 1
        )
    }
}
