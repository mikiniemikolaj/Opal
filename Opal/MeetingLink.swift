import Foundation

struct MeetingLink: Equatable {
    enum Service: String {
        case zoom = "Zoom"
        case meet = "Google Meet"
        case teams = "Teams"
    }

    let service: Service
    let url: URL

    init?(url: URL) {
        guard url.scheme?.lowercased() == "https",
              url.user == nil,
              let host = url.host?.lowercased(),
              let service = Self.service(host: host, path: url.path) else { return nil }
        self.service = service
        self.url = url
    }

    static func find(in texts: [String?]) -> MeetingLink? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return nil }
        for text in texts.compactMap({ $0 }) {
            let matches = detector.matches(in: text, range: NSRange(text.startIndex..., in: text))
            if let link = matches.lazy.compactMap({ $0.url.flatMap(MeetingLink.init) }).first {
                return link
            }
        }
        return nil
    }

    private static func service(host: String, path: String) -> Service? {
        let parts = path.split(separator: "/").map { $0.lowercased() }
        guard let first = parts.first else { return nil }
        switch host {
        case _ where host == "zoom.us" || host.hasSuffix(".zoom.us"):
            return parts.count > 1 && ["j", "my", "w", "s"].contains(first) ? .zoom : nil
        case "meet.google.com":
            let isCode = first.range(of: "^[a-z]{3}-[a-z]{4}-[a-z]{3}$", options: .regularExpression) != nil
            return isCode || (first == "lookup" && parts.count > 1) ? .meet : nil
        case "teams.microsoft.com", "teams.live.com", "teams.cloud.microsoft":
            return (first == "l" && parts.count > 2 && parts[1] == "meetup-join") || (first == "meet" && parts.count > 1) ? .teams : nil
        default:
            return nil
        }
    }
}
