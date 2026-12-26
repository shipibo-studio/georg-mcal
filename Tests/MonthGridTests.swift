import Foundation
import Testing

struct MonthGridTests {

    private func components(_ date: Date, _ calendar: Calendar) -> [Int] {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return [parts.year!, parts.month!, parts.day!]
    }

    @Test(arguments: [(1, [2026, 11, 29]), (2, [2026, 11, 30])])
    func startsOnTheReadersFirstWeekday(firstWeekday: Int, first: [Int]) {
        let calendar = Fixtures.calendar(firstWeekday: firstWeekday)
        let grid = MonthGrid(containing: Fixtures.nine, calendar: calendar)
        #expect(grid.days.count == 42)
        #expect(components(grid.days[0], calendar) == first)
        #expect(components(grid.month, calendar) == [2026, 12, 1])
        #expect(!grid.isInMonth(grid.days[0], calendar: calendar))
    }

    /// Chile changes the clock at midnight, so one day a year begins at 01:00.
    @Test(arguments: ["America/Santiago", "UTC", "Asia/Kolkata", "Pacific/Apia"])
    func everyDayIsConsecutiveAllYear(timeZone: String) {
        let calendar = Fixtures.calendar(timeZone)
        for month in 0..<12 {
            let date = calendar.date(byAdding: .month, value: month, to: Fixtures.nine)!
            let grid = MonthGrid(containing: date, calendar: calendar)
            #expect(Set(grid.days).count == 42)
            for (day, next) in zip(grid.days, grid.days.dropFirst()) {
                // Ordinals, not elapsed time: the short day lasts 23 hours.
                let ordinals = [day, next].map { calendar.ordinality(of: .day, in: .era, for: $0)! }
                #expect(ordinals[1] - ordinals[0] == 1)
                #expect(calendar.startOfDay(for: next) == next)
            }
            #expect(grid.interval.contains(date))
        }
    }

    @Test func countsMeetingsPerDay() {
        let calendar = Fixtures.calendar()
        let grid = MonthGrid(containing: Fixtures.nine, calendar: calendar)
        let day = calendar.startOfDay(for: Fixtures.nine)
        let next = calendar.date(byAdding: .day, value: 1, to: day)!
        let untilMidnight = Fixtures.meeting("Until midnight", at: 14 * 60, for: 60)
        let acrossMidnight = Fixtures.meeting("Across", at: 14 * 60, for: 120)
        let instant = Fixtures.meeting("Instant", at: -9 * 60, for: 0)
        #expect(grid.meetingCounts([untilMidnight]) == [day: 1])
        #expect(grid.meetingCounts([instant]) == [day: 1])
        #expect(grid.meetingCounts([untilMidnight, acrossMidnight]) == [day: 2, next: 1])
    }

    @Test func weekdayInitialsFollowTheGrid() {
        let symbols = MonthGrid.weekdaySymbols(Fixtures.calendar(firstWeekday: 2)).map(\.full)
        #expect(symbols.count == 7)
        #expect(symbols.first == Fixtures.calendar().standaloneWeekdaySymbols[1])
        #expect(symbols.last == Fixtures.calendar().standaloneWeekdaySymbols[0])
    }
}
