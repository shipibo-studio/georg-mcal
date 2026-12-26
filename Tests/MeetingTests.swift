import Foundation
import Testing

struct MeetingTests {

    @Test func keepsTheCopyThatCanBeJoined() {
        let call = URL(string: "https://meet.google.com/abc-defg-hij")
        let plain = Fixtures.meeting(at: 0, id: "a")
        let joinable = Fixtures.meeting(at: 0, call: call, id: "b")
        #expect([plain, joinable].sortedWithoutDuplicates() == [joinable])
        #expect([joinable, plain].sortedWithoutDuplicates() == [joinable])
    }

    @Test func sortsByStartAndKeepsDifferentMeetings() {
        let late = Fixtures.meeting("Late", at: 60)
        let early = Fixtures.meeting("Early", at: 0)
        let sameHour = Fixtures.meeting("Other", at: 0)
        #expect([late, sameHour, early].sortedWithoutDuplicates() == [early, sameHour, late])
    }
}
