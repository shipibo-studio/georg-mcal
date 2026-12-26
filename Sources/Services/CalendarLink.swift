import Foundation

/// Links Calendar itself understands. Opening one needs no permission.
enum CalendarLink {

    /// Shows an event, with its details open. A repeating event needs the start of the
    /// occurrence as well, or Calendar shows the first one ever.
    static func event(id: String, occurrence: Date?) -> URL? {
        guard let id = id.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_.")))
        else { return nil }
        let path = [occurrence.map(stamp), id].compactMap { $0 }.joined(separator: "/")
        return URL(string: "ical://ekevent/\(path)?method=show&options=more")
    }

    /// `20261226T143000Z`: iCalendar's UTC form.
    private static func stamp(_ date: Date) -> String {
        date.formatted(
            .iso8601.year().month().day()
                .time(includingFractionalSeconds: false)
                .dateSeparator(.omitted).timeSeparator(.omitted)
        ) + "Z"
    }
}
