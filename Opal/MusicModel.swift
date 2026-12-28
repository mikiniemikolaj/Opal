import AppKit
import Combine

@MainActor
final class MusicModel: ObservableObject {
    typealias Script = (String, [String]) async throws -> String

    @Published private(set) var track: Track?
    @Published private(set) var cover: Cover?
    @Published private(set) var deniedPlayer: MusicPlayer?

    private let runScript: Script
    private let runningPlayers: () -> [MusicPlayer]
    private var subscriptions = Set<AnyCancellable>()
    private var isRefreshing = false
    private var needsRefresh = false
    private var artworkTask: Task<Void, Never>?

    init(runScript: @escaping Script = { try await ScriptRunner.run($0, arguments: $1) },
         runningPlayers: @escaping () -> [MusicPlayer] = MusicModel.openPlayers) {
        self.runScript = runScript
        self.runningPlayers = runningPlayers
    }

    func start() {
        for player in MusicPlayer.allCases {
            DistributedNotificationCenter.default()
                .publisher(for: player.changeNotification)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.refresh() }
                .store(in: &subscriptions)
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.publisher(for: NSWorkspace.didTerminateApplicationNotification)
            .merge(with: workspace.publisher(for: NSWorkspace.didLaunchApplicationNotification))
            .filter { notification in
                let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                return app?.bundleIdentifier.flatMap(MusicPlayer.init) != nil
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &subscriptions)
        refresh()
    }

    func refresh() {
        needsRefresh = true
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            while needsRefresh {
                needsRefresh = false
                await readPlayers()
            }
            isRefreshing = false
        }
    }

    func send(_ command: MusicCommand) {
        guard var current = track else { return }
        let now = Date()
        switch command {
        case .playPause:
            current.position = current.position(at: now)
            current.isPlaying.toggle()
            current.updatedAt = now
            track = current
        case .seek(let seconds):
            current.position = seconds
            current.updatedAt = now
            track = current
        case .next, .previous:
            break
        }
        let player = current.player
        Task {
            _ = try? await runScript(player.commandScript(command), [])
            try? await Task.sleep(for: .milliseconds(250))
            refresh()
        }
    }

    private func readPlayers() async {
        var found: [Track] = []
        var denied: MusicPlayer?
        for player in runningPlayers() {
            do {
                let output = try await runScript(player.stateScript, [])
                if let track = Track(player: player, output: output, at: Date()) {
                    found.append(track)
                }
            } catch ScriptError.accessDenied {
                denied = denied ?? player
            } catch {
                continue
            }
        }
        let best = found.first(where: \.isPlaying)
            ?? found.first { $0.player == track?.player }
            ?? found.first
        deniedPlayer = best == nil ? denied : nil
        show(best)
    }

    private func show(_ newTrack: Track?) {
        let changed = newTrack?.id != track?.id || newTrack?.player != track?.player
        track = newTrack
        guard changed else { return }
        artworkTask?.cancel()
        guard let newTrack else {
            cover = nil
            return
        }
        artworkTask = Task {
            let loaded = await loadCover(for: newTrack)
            guard !Task.isCancelled else { return }
            cover = loaded
        }
    }

    private func loadCover(for track: Track) async -> Cover? {
        switch track.player {
        case .spotify:
            guard let url = track.artworkURL,
                  let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
            return Cover(data: data)
        case .appleMusic:
            let file = FileManager.default.temporaryDirectory
                .appendingPathComponent("opal-artwork-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: file) }
            guard (try? await runScript(MusicPlayer.artworkScript, [file.path])) != nil,
                  let data = try? Data(contentsOf: file) else { return nil }
            return Cover(data: data)
        }
    }

    nonisolated private static func openPlayers() -> [MusicPlayer] {
        MusicPlayer.allCases.filter {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0.rawValue).isEmpty
        }
    }
}
