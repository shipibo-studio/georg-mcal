import Foundation

/// The days a month view shows: whole weeks, starting on the reader's first weekday.
struct MonthGrid: Hashable, Sendable {
    /// Always six rows, so the popover keeps its height from one month to the next.
    static let weeks = 6
    static let daysPerWeek = 7

    /// The first instant of the month.
    let month: Date
    /// The first instant of each day shown, leading and trailing days included.
    let days: [Date]
    /// From the first day shown to the end of the last one.
    let interval: DateInterval

    init(containing date: Date, calendar: Calendar) {
        let month = calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: month)
        let leading = (weekday - calendar.firstWeekday + Self.daysPerWeek) % Self.daysPerWeek
        // Added as calendar days, not as 24 hours, and re-anchored to the start of each
        // day: in some time zones, Chile's among them, a day begins at 01:00 when the
        // clock changes at midnight.
        func day(_ offset: Int) -> Date {
            calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset - leading, to: month) ?? month)
        }
        let count = Self.weeks * Self.daysPerWeek
        self.month = month
        days = (0..<count).map(day)
        interval = DateInterval(start: day(0), end: day(count))
    }

    func isInMonth(_ day: Date, calendar: Calendar) -> Bool {
        calendar.isDate(day, equalTo: month, toGranularity: .month)
    }

    /// The days shown that hold a meeting, with how many. One that crosses midnight
    /// counts on both sides; one that ends exactly at midnight does not.
    func meetingCounts(_ meetings: [Meeting]) -> [Date: Int] {
        var counts: [Date: Int] = [:]
        for (index, day) in days.enumerated() {
            let end = index + 1 < days.count ? days[index + 1] : interval.end
            let count = meetings.count { $0.start < end && ($0.end > day || $0.start >= day) }
            if count > 0 { counts[day] = count }
        }
        return counts
    }

    /// Weekday initials in the order the grid shows them.
    static func weekdaySymbols(_ calendar: Calendar) -> [(short: String, full: String)] {
        let short = calendar.veryShortStandaloneWeekdaySymbols
        let full = calendar.standaloneWeekdaySymbols
        return (0..<daysPerWeek).map { offset in
            let index = (calendar.firstWeekday - 1 + offset) % daysPerWeek
            return (short[index], full[index])
        }
    }
}
