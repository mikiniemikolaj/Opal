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

    func position(at date: Date) -> TimeInterval {
        let elapsed = isPlaying ? max(0, date.timeIntervalSince(updatedAt)) : 0
        let current = max(0, position + elapsed)
        return duration > 0 ? min(current, duration) : current
    }

    func continues(_ other: Track) -> Bool {
        var moved = other
        moved.position = position
        moved.updatedAt = updatedAt
        return moved == self && abs(other.position(at: updatedAt) - position) < 0.2
    }
}
