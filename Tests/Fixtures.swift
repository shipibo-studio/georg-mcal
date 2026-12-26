import Foundation

enum Fixtures {
    /// 2026-12-26 09:00 UTC, a Saturday.
    static let nine = Date(timeIntervalSince1970: 1_798_275_600)

    static func calendar(_ timeZone: String = "UTC", firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZone)!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    /// Starts `minutes` after nine.
    static func meeting(
        _ title: String = "Daily", at minutes: Double, for length: Double = 30, call: URL? = nil, id: String? = nil
    ) -> Meeting {
        let start = nine.addingTimeInterval(minutes * 60)
        return Meeting(
            id: id ?? "\(title)/\(minutes)", title: title, start: start, end: start + length * 60,
            calendarColor: .init(0x1badf8), videoCall: call, calendarLink: nil
        )
    }
}
