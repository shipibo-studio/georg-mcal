import Foundation

/// Finds the video call of a meeting in what its organizer wrote.
///
/// Anyone who can send an invitation controls this text, and the result becomes a
/// button called Join. So a link only counts when it is `https`, on a service known by
/// its exact domain, on a path that service uses for meetings. Anything else is ignored
/// here, and stays in Calendar for the reader to judge.
enum VideoCallLink {

    /// Invitations can carry whole email threads; the link is near the top.
    static let maxScannedLength = 20_000

    private struct Service {
        let domain: String
        /// Whether `something.domain` belongs to the service too.
        let allowsSubdomains: Bool
        /// How the path of a meeting starts, slash included.
        let paths: [String]
    }

    private static let services = [
        Service(domain: "meet.google.com", allowsSubdomains: false, paths: ["/"]),
        Service(domain: "zoom.us", allowsSubdomains: true, paths: ["/j/", "/my/", "/w/", "/s/", "/wc/"]),
        Service(domain: "teams.microsoft.com", allowsSubdomains: false, paths: ["/l/meetup-join/", "/meet/"]),
        Service(domain: "teams.live.com", allowsSubdomains: false, paths: ["/meet/"]),
        Service(domain: "webex.com", allowsSubdomains: true, paths: ["/meet/", "/join/", "/wbxmjs/"]),
        Service(domain: "facetime.apple.com", allowsSubdomains: false, paths: ["/join"]),
        Service(domain: "whereby.com", allowsSubdomains: true, paths: ["/"]),
        Service(domain: "meet.jit.si", allowsSubdomains: false, paths: ["/"]),
    ]

    /// The event's own URL first, then its location, then its notes.
    static func find(url: URL?, location: String?, notes: String?) -> URL? {
        if let url, isMeeting(url) { return url }
        for text in [location, notes] {
            if let text, let found = firstMeeting(in: text) { return found }
        }
        return nil
    }

    static func isMeeting(_ url: URL) -> Bool {
        guard
            url.scheme?.lowercased() == "https",
            // `https://meet.google.com@evil.example` shows one host and opens another.
            url.user == nil, url.password == nil, url.port == nil,
            let host = url.host()?.lowercased()
        else { return false }
        let path = url.path(percentEncoded: true)
        return services.contains { service in
            let isHost = host == service.domain
                || (service.allowsSubdomains && host.hasSuffix("." + service.domain))
            return isHost && service.paths.contains { path.hasPrefix($0) && path.count > 1 }
        }
    }

    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    private static func firstMeeting(in text: String) -> URL? {
        let scanned = String(text.prefix(maxScannedLength))
        // Most events carry no link at all; skip the detector for those.
        guard scanned.contains("://") || services.contains(where: { scanned.contains($0.domain) }) else { return nil }
        let matches = detector?.matches(in: scanned, range: NSRange(scanned.startIndex..., in: scanned)) ?? []
        return matches.lazy.compactMap(\.url).first(where: isMeeting)
    }
}
