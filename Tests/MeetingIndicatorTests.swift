import Foundation
import Testing

struct MeetingIndicatorTests {

    private let endOfDay = Fixtures.nine.addingTimeInterval(15 * 3600)

    private func evaluate(_ meetings: [Meeting], at minutes: Double = 0) -> (MeetingIndicator, Double?) {
        let now = Fixtures.nine.addingTimeInterval(minutes * 60)
        let result = MeetingIndicator.evaluate(meetings, at: now, lead: 600, endOfDay: endOfDay)
        return (result.indicator, result.nextChange.map { $0.timeIntervalSince(Fixtures.nine) / 60 })
    }

    @Test func emptyDayIsFreeAndNeverWakes() {
        let (indicator, next) = evaluate([])
        #expect(indicator == .free)
        #expect(next == nil)
    }

    @Test func distantMeetingWaitsForItsLeadTime() {
        let meeting = Fixtures.meeting(at: 60)
        let (indicator, next) = evaluate([meeting])
        #expect(indicator == .today(meeting))
        #expect(next == 50)
    }

    @Test(arguments: [(50.0, 10, 51.0), (50.5, 10, 51.0), (51.0, 9, 52.0), (59.0, 1, 60.0), (59.9, 1, 60.0)])
    func countsDownByTheMinute(at now: Double, minutes: Int, next: Double) {
        let meeting = Fixtures.meeting(at: 60)
        let (indicator, change) = evaluate([meeting], at: now)
        #expect(indicator == .soon(meeting, minutes: minutes))
        #expect(abs((change ?? 0) - next) < 0.001)
    }

    @Test func justStartedThenUnderwayThenOver() {
        let meeting = Fixtures.meeting(at: 0)
        #expect(evaluate([meeting], at: 0).0 == .now(meeting))
        #expect(evaluate([meeting], at: 0).1 == 5)
        #expect(evaluate([meeting], at: 5).0 == .today(meeting))
        #expect(evaluate([meeting], at: 5).1 == 30)
        #expect(evaluate([meeting], at: 30).0 == .free)
    }

    @Test func nextOneIsAnnouncedDuringALongMeeting() {
        let long = Fixtures.meeting("Workshop", at: -60, for: 180)
        let next = Fixtures.meeting("Call", at: 8)
        #expect(evaluate([long, next]).0 == .soon(next, minutes: 8))
    }

    @Test func backToBackPrefersTheOneThatJustStarted() {
        let first = Fixtures.meeting("First", at: -4, for: 4.5)
        let second = Fixtures.meeting("Second", at: 0)
        #expect(evaluate([first, second]).0 == .now(second))
    }

    @Test func tomorrowIsNotTodayButCanBeSoon() {
        let afterMidnight = Fixtures.meeting(at: 15 * 60 + 5)
        #expect(evaluate([afterMidnight]).0 == .free)
        #expect(evaluate([afterMidnight], at: 15 * 60 - 1).0 == .soon(afterMidnight, minutes: 6))
    }

    /// Follows the wake-ups the app would schedule through a whole day: each one moves
    /// forward, and there are few of them.
    @Test func wakesOnlyWhenSomethingChanges() {
        let meetings = [Fixtures.meeting(at: 30), Fixtures.meeting("B", at: 60, for: 60), Fixtures.meeting("C", at: 300)]
        var now = 0.0
        var wakes = 0
        while let next = evaluate(meetings, at: now).1 {
            #expect(next > now)
            guard next > now, wakes < 100 else { break }
            now = next
            wakes += 1
        }
        #expect(evaluate(meetings, at: now).0 == .free)
        #expect(wakes <= meetings.count * 13)
    }
}
