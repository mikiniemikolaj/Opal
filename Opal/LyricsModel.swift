import Combine
import Foundation

@MainActor
final class LyricsModel: ObservableObject {
    @Published private(set) var lyrics: Lyrics?

    private let service: LyricsService
    private var cache: [String: Lyrics?] = [:]
    private var currentID: String?
    private var task: Task<Void, Never>?

    init(service: LyricsService = LyricsService()) {
        self.service = service
    }

    func load(for track: Track?) {
        guard track?.id != currentID else { return }
        task?.cancel()
        currentID = track?.id
        lyrics = nil
        guard let track else { return }
        if let cached = cache[track.id] {
            lyrics = cached
            return
        }
        task = Task {
            do {
                let loaded = try await service.lyrics(for: track)
                if cache.count >= 50 { cache.removeAll() }
                cache[track.id] = .some(loaded)
                guard !Task.isCancelled else { return }
                lyrics = loaded
            } catch {
                if !Task.isCancelled { currentID = nil }
            }
        }
    }
}
