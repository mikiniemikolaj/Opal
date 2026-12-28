import Combine
import Foundation

@MainActor
final class LyricsModel: ObservableObject {
    @Published private(set) var lyrics: Lyrics?
    @Published private(set) var hasColumn = false
    @Published private(set) var isLoading = false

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
        isLoading = false
        guard let track else {
            hasColumn = false
            return
        }
        if let cached = cache[track.id] {
            show(cached)
            return
        }
        isLoading = true
        task = Task {
            do {
                let loaded = try await service.lyrics(for: track)
                if cache.count >= 50 { cache.removeAll() }
                cache[track.id] = .some(loaded)
                guard !Task.isCancelled else { return }
                show(loaded)
            } catch {
                guard !Task.isCancelled else { return }
                currentID = nil
                isLoading = false
                hasColumn = false
            }
        }
    }

    private func show(_ loaded: Lyrics?) {
        lyrics = loaded
        isLoading = false
        hasColumn = loaded != nil
    }
}
