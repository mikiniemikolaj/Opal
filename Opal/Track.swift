import Foundation

struct Track: Equatable {
    let player: MusicPlayer
    let id: String
    let title: String
    let artist: String
    let artworkURL: URL?
    let duration: TimeInterval
    var isPlaying: Bool
    var position: TimeInterval
    var updatedAt: Date

    init?(player: MusicPlayer, output: String, at date: Date) {
        let fields = output.components(separatedBy: "\u{1F}")
        guard fields.count == 7, !fields[2].isEmpty else { return nil }
        self.player = player
        isPlaying = fields[0] == "1"
        id = fields[1]
        title = fields[2]
        artist = fields[3]
        position = Self.seconds(fields[4])
        duration = Self.seconds(fields[5])
        artworkURL = URL(string: fields[6]).flatMap { $0.scheme == "https" ? $0 : nil }
        updatedAt = date
    }

    func position(at date: Date) -> TimeInterval {
        let elapsed = isPlaying ? max(0, date.timeIntervalSince(updatedAt)) : 0
        let current = max(0, position + elapsed)
        return duration > 0 ? min(current, duration) : current
    }

    private static func seconds(_ milliseconds: String) -> TimeInterval {
        (Double(milliseconds.replacingOccurrences(of: ",", with: ".")) ?? 0) / 1000
    }
}
