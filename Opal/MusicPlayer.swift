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

    var stateScript: String {
        let identifier: String
        let milliseconds: String
        let artwork: String
        switch self {
        case .spotify:
            identifier = "id of current track"
            milliseconds = "get duration of current track"
            artwork = "artwork url of current track"
        case .appleMusic:
            identifier = "persistent ID of current track"
            milliseconds = "(get duration of current track) * 1000"
            artwork = "\"\""
        }
        return """
        tell application id "\(rawValue)"
            if player state is stopped then return ""
            set playbackFlag to "0"
            if player state is playing then set playbackFlag to "1"
            set lengthValue to 0
            try
                set lengthValue to round (\(milliseconds))
            end try
            set positionValue to 0
            try
                set positionValue to round ((player position) * 1000)
            end try
            set artworkValue to ""
            try
                set artworkValue to \(artwork)
            end try
            set fieldMark to character id 31
            return playbackFlag & fieldMark & (\(identifier)) & fieldMark & (name of current track) & fieldMark & (artist of current track) & fieldMark & positionValue & fieldMark & lengthValue & fieldMark & artworkValue
        end tell
        """
    }

    static let artworkScript = """
    on run argv
        tell application id "com.apple.Music" to set artworkData to raw data of artwork 1 of current track
        set target to open for access (POSIX file (item 1 of argv)) with write permission
        set eof target to 0
        write artworkData to target
        close access target
    end run
    """

    func commandScript(_ command: MusicCommand) -> String {
        "tell application id \"\(rawValue)\" to \(command.script)"
    }
}

enum MusicCommand: Equatable {
    case playPause
    case next
    case previous
    case seek(TimeInterval)

    var script: String {
        switch self {
        case .playPause: "playpause"
        case .next: "next track"
        case .previous: "previous track"
        case .seek(let seconds): "set player position to \(Int(seconds.rounded()))"
        }
    }
}
