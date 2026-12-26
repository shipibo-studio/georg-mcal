import Foundation

/// One occurrence of a timed calendar event, copied out of EventKit so that nothing
/// past `CalendarStore` holds on to the event store's objects.
struct Meeting: Identifiable, Hashable, Sendable {
    /// Unique per occurrence: every instance of a repeating event shares its event id.
    let id: String
    let title: String
    let start: Date
    let end: Date
    let calendarColor: GeorgTokens.RGBA
    let videoCall: URL?
    /// Opens this occurrence in Calendar.
    let calendarLink: URL?

    func isOver(at now: Date) -> Bool { end <= now }
    func isUnderway(at now: Date) -> Bool { start <= now && now < end }
}

extension Array where Element == Meeting {

    /// In start order, once each. A meeting often sits in two calendars (work and
    /// personal, or a shared one); the copy that can be joined is the one kept.
    func sortedWithoutDuplicates() -> [Meeting] {
        var kept: [Slot: Meeting] = [:]
        for meeting in self {
            let key = Slot(title: meeting.title, start: meeting.start, end: meeting.end)
            if let existing = kept[key], existing.videoCall != nil || meeting.videoCall == nil { continue }
            kept[key] = meeting
        }
        return kept.values.sorted {
            ($0.start, $0.end, $0.title, $0.id) < ($1.start, $1.end, $1.title, $1.id)
        }
    }
}

/// What makes two calendar entries the same meeting.
private struct Slot: Hashable {
    let title: String
    let start: Date
    let end: Date
}
