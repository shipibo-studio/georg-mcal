import Foundation

/// Where the meetings come from: the reader's calendars, or the invented ones of
/// `make demo`.
protocol MeetingSource: Sendable {
    var access: CalendarStore.Access { get }
    func requestAccess() async -> CalendarStore.Access
    func calendars() async -> [CalendarSource]
    func meetings(in interval: DateInterval, hiding hidden: Set<String>) async -> [Meeting]
}

extension CalendarStore: MeetingSource {
    nonisolated var access: Access { Self.access }
}
