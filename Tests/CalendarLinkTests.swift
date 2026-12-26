import AppKit
import Testing

struct CalendarLinkTests {

    @Test func linksASingleEvent() {
        #expect(CalendarLink.event(id: "ABC-123", occurrence: nil)?.absoluteString
            == "ical://ekevent/ABC-123?method=show&options=more")
    }

    @Test func linksOneOccurrenceInUTC() {
        #expect(CalendarLink.event(id: "ABC-123", occurrence: Fixtures.nine)?.absoluteString
            == "ical://ekevent/20261226T090000Z/ABC-123?method=show&options=more")
    }

    @Test func anIdCannotAddToTheLink() {
        #expect(CalendarLink.event(id: "a/../b?method=x#y", occurrence: nil)?.absoluteString
            == "ical://ekevent/a%2F..%2Fb%3Fmethod%3Dx%23y?method=show&options=more")
    }

    /// The codes come from Calendar's own scripting dictionary (`sdef Calendar.app`).
    @Test func asksCalendarForTheDay() {
        let event = CalendarApp.viewCalendarEvent(at: Fixtures.nine)
        #expect(event.eventClass == 0x7772_6274) // wrbt
        #expect(event.eventID == 0x6165_6339) // aec9
        #expect(event.paramDescriptor(forKeyword: CalendarApp.fourCharCode("wtdt"))?.dateValue == Fixtures.nine)
    }
}
