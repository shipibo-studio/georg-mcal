import Foundation

/// What the menu bar item says, and when it will next have something different to say.
enum MeetingIndicator: Hashable, Sendable {
    /// Nothing left today.
    case free
    /// Meetings left today, none of them close.
    case today(Meeting)
    /// Starts within the reader's lead time, in this many minutes, rounded up.
    case soon(Meeting, minutes: Int)
    /// Has just started.
    case now(Meeting)

    /// How long a meeting that started keeps calling for attention. After this the
    /// reader is in it or is not going, and the item is about the next one.
    static let grace: TimeInterval = 5 * 60

    /// Works on `meetings` in start order. `endOfDay` keeps tomorrow's meetings out of
    /// `.today`, while one just after midnight still announces itself as `.soon`.
    static func evaluate(
        _ meetings: [Meeting], at now: Date, lead: TimeInterval, endOfDay: Date
    ) -> (indicator: MeetingIndicator, nextChange: Date?) {
        let pending = meetings.filter { !$0.isOver(at: now) }
        let changes = pending
            .flatMap { [$0.start - lead, $0.start, $0.start + grace, $0.end] }
            .filter { $0 > now }
            .min()

        // The latest to start: the one the reader is expected in, back to back or not.
        if let started = pending.last(where: { $0.start <= now && now < $0.start + grace }) {
            return (.now(started), changes)
        }
        if let next = pending.first(where: { $0.start > now }), next.start - lead <= now {
            let minutes = Int((next.start.timeIntervalSince(now) / 60).rounded(.up))
            let nextMinute = next.start - TimeInterval(minutes - 1) * 60
            return (.soon(next, minutes: minutes), [changes, nextMinute].compactMap { $0 }.min())
        }
        // The next to start, or the one underway when it is the last of the day.
        let left = pending.filter { $0.start < endOfDay }
        if let next = left.first(where: { $0.start > now }) ?? left.last {
            return (.today(next), changes)
        }
        return (.free, changes)
    }
}
