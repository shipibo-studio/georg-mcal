import Foundation
import Testing

struct VideoCallLinkTests {

    @Test(arguments: [
        "https://meet.google.com/abc-defg-hij",
        "https://zoom.us/j/123456789?pwd=abc",
        "https://us02web.zoom.us/j/123456789",
        "https://company.zoom.us/my/someone",
        "https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0?context=%7b%7d",
        "https://teams.microsoft.com/meet/123?p=x",
        "https://teams.live.com/meet/123",
        "https://company.webex.com/meet/someone",
        "https://facetime.apple.com/join#v=1&p=x",
        "https://whereby.com/room",
        "https://meet.jit.si/Room",
        "HTTPS://MEET.GOOGLE.COM/abc-defg-hij",
    ])
    func recognizesMeetings(_ link: String) throws {
        #expect(VideoCallLink.isMeeting(try #require(URL(string: link))))
    }

    /// What an invitation written by a stranger could try.
    @Test(arguments: [
        "http://meet.google.com/abc-defg-hij",
        "https://meet.google.com@evil.example/abc",
        "https://user:pass@meet.google.com/abc",
        "https://meet.google.com:8443/abc",
        "https://meet.google.com.evil.example/abc",
        "https://evilzoom.us/j/123",
        "https://evil.example/https://zoom.us/j/123",
        "https://evil.example/?u=meet.google.com/abc",
        "https://zoom.us/download",
        "https://meet.google.com/",
        "file:///Applications/Calculator.app",
        "javascript:alert(1)",
        "zoommtg://zoom.us/join?confno=1",
        "smb://meet.google.com/share",
    ])
    func ignoresEverythingElse(_ link: String) {
        guard let url = URL(string: link) else { return }
        #expect(!VideoCallLink.isMeeting(url))
    }

    @Test func looksInTheUrlThenTheLocationThenTheNotes() {
        let zoom = URL(string: "https://zoom.us/j/1")
        let meet = "Join with Google Meet: https://meet.google.com/abc-defg-hij\nMore: https://support.google.com/a"
        #expect(VideoCallLink.find(url: zoom, location: nil, notes: meet) == zoom)
        #expect(VideoCallLink.find(url: URL(string: "https://example.com"), location: "https://zoom.us/j/1", notes: meet) == zoom)
        #expect(VideoCallLink.find(url: nil, location: "Room 4", notes: meet)?.absoluteString == "https://meet.google.com/abc-defg-hij")
        #expect(VideoCallLink.find(url: nil, location: nil, notes: "See you there") == nil)
    }

    @Test func stopsReadingVeryLongNotes() {
        let notes = String(repeating: "a ", count: VideoCallLink.maxScannedLength) + "https://zoom.us/j/1"
        #expect(VideoCallLink.find(url: nil, location: nil, notes: notes) == nil)
    }
}
