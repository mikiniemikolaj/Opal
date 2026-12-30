import Foundation

enum MusicPlayer: String, CaseIterable {
    case spotify = "com.spotify.client"
    case appleMusic = "com.apple.Music"

    var name: String {
        switch self {
        case .spotify: "Spotify"
        case .appleMusic: "Muzyka"
        }
    }

    var changeNotification: Notification.Name {
        switch self {
        case .spotify: Notification.Name("com.spotify.client.PlaybackStateChanged")
        case .appleMusic: Notification.Name("com.apple.Music.playerInfo")
        }
    }

    private var suite: String {
        switch self {
        case .spotify: "spfy"
        case .appleMusic: "hook"
        }
    }

    func currentTrack(known: Track?) throws -> Track? {
        let app = NSAppleEventDescriptor.null()
        let state = try AppleEvents.get(app.property("pPlS"), from: rawValue)?.enumCodeValue
        guard let state, state != "kPSS".code else { return nil }
        let current = app.property("pTrk")
        func text(_ code: String) throws -> String {
            try AppleEvents.get(current.property(code), from: rawValue)?.stringValue ?? ""
        }
        func number(_ object: NSAppleEventDescriptor) -> Double {
            (try? AppleEvents.get(object, from: rawValue))?.doubleValue ?? 0
        }
        let id = try text(self == .spotify ? "ID  " : "pPIS")
        if var track = known, track.player == self, track.id == id, !id.isEmpty, track.duration > 0 {
            track.isPlaying = state == "kPSP".code
            track.position = number(app.property("pPos"))
            track.updatedAt = Date()
            return track
        }
        let title = try text("pnam")
        guard !title.isEmpty else { return nil }
        let artist = try text("pArt")
        let length = number(current.property("pDur"))
        let artwork = self == .spotify ? (try? text("aUrl")).flatMap(URL.init) : nil
        return Track(player: self,
                     id: id,
                     title: title,
                     artist: artist,
                     artworkURL: artwork.flatMap { $0.scheme == "https" ? $0 : nil },
                     duration: self == .spotify ? length / 1000 : length,
                     isPlaying: state == "kPSP".code,
                     position: number(app.property("pPos")),
                     updatedAt: Date())
    }

    func send(_ command: MusicCommand) throws {
        switch command {
        case .playPause: try AppleEvents.send(suite, "PlPs", to: rawValue)
        case .next: try AppleEvents.send(suite, "Next", to: rawValue)
        case .previous: try AppleEvents.send(suite, "Prev", to: rawValue)
        case .seek(let seconds):
            try AppleEvents.set(NSAppleEventDescriptor.null().property("pPos"),
                                to: NSAppleEventDescriptor(double: seconds.rounded()),
                                in: rawValue)
        }
    }

    func artwork() throws -> Data? {
        let picture = NSAppleEventDescriptor.null().property("pTrk").element("cArt", at: 1).property("pRaw")
        return try AppleEvents.get(picture, from: rawValue)?.data
    }
}

enum MusicCommand: Equatable {
    case playPause
    case next
    case previous
    case seek(TimeInterval)
}
