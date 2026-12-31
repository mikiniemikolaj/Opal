import AppKit
import Combine

enum UpdatePhase: Equatable {
    case idle
    case checking
    case current
    case available
    case downloading
    case installing
    case failed(String)
}

@MainActor
final class UpdateModel: ObservableObject {
    private enum Key {
        static let isAutomatic = "checksForUpdates"
        static let shownVersion = "updateShownVersion"
        static let shownDate = "updateShownDate"
        static let checkDate = "updateCheckDate"
    }

    private static let firstCheck: Duration = .seconds(10)
    private static let interval: Duration = .seconds(6 * 3600)
    private static let reminderPause: TimeInterval = 24 * 3600

    @Published private(set) var release: AppRelease?
    @Published private(set) var phase = UpdatePhase.idle
    @Published var isAutomatic: Bool {
        didSet {
            defaults.set(isAutomatic, forKey: Key.isAutomatic)
            if isAutomatic != oldValue { start() }
        }
    }
    @Published private(set) var checkDate: Date? {
        didSet { defaults.set(checkDate, forKey: Key.checkDate) }
    }
    let announcements = PassthroughSubject<Void, Never>()

    let version: AppVersion
    let canInstall: Bool
    private let feed: ReleaseFeed
    private let download: (AppRelease) async throws -> URL
    private let install: (URL, AppVersion) async throws -> Void
    private let openPage: (URL) -> Void
    private let quit: @MainActor () -> Void
    private let defaults: UserDefaults
    private var schedule: Task<Void, Never>?

    init(version: AppVersion = .current,
         feed: ReleaseFeed = ReleaseFeed(),
         installer: UpdateInstaller = UpdateInstaller(),
         canInstall: Bool? = nil,
         download: ((AppRelease) async throws -> URL)? = nil,
         install: ((URL, AppVersion) async throws -> Void)? = nil,
         openPage: @escaping (URL) -> Void = { NSWorkspace.shared.open($0) },
         quit: @escaping @MainActor () -> Void = { NSApplication.shared.terminate(nil) },
         defaults: UserDefaults = .standard) {
        self.version = version
        self.feed = feed
        self.canInstall = canInstall ?? installer.canInstall
        self.download = download ?? { try await installer.download($0) }
        self.install = install ?? { try await installer.install($0, version: $1) }
        self.openPage = openPage
        self.quit = quit
        self.defaults = defaults
        defaults.register(defaults: [Key.isAutomatic: true])
        isAutomatic = defaults.bool(forKey: Key.isAutomatic)
        checkDate = defaults.object(forKey: Key.checkDate) as? Date
    }

    var isBusy: Bool {
        phase == .checking || phase == .downloading || phase == .installing
    }

    func start() {
        schedule?.cancel()
        schedule = nil
        guard isAutomatic else { return }
        schedule = Task { [weak self] in
            try? await Task.sleep(for: Self.firstCheck)
            while !Task.isCancelled {
                await self?.checkQuietly()
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    func checkQuietly(at date: Date = Date()) async {
        guard !isBusy, let latest = try? await feed.latest(), !isBusy else { return }
        checkDate = Date()
        guard latest.version > version else {
            release = nil
            phase = .idle
            return
        }
        release = latest
        phase = .available
        let wasShown = defaults.string(forKey: Key.shownVersion) == latest.version.description
        let shownDate = defaults.object(forKey: Key.shownDate) as? Date ?? .distantPast
        guard !wasShown || date.timeIntervalSince(shownDate) >= Self.reminderPause else { return }
        defaults.set(latest.version.description, forKey: Key.shownVersion)
        defaults.set(date, forKey: Key.shownDate)
        announcements.send()
    }

    func check() async {
        guard !isBusy else { return }
        phase = .checking
        do {
            let latest = try await feed.latest()
            checkDate = Date()
            release = latest.version > version ? latest : nil
            phase = release == nil ? .current : .available
        } catch {
            phase = .failed("Nie udało się sprawdzić aktualizacji")
        }
        announcements.send()
    }

    func update() async {
        guard let release, !isBusy else { return }
        guard canInstall else {
            openPage(release.page)
            return
        }
        phase = .downloading
        announcements.send()
        do {
            let file = try await download(release)
            phase = .installing
            try await install(file, release.version)
            quit()
        } catch {
            phase = .failed(Self.message(for: error))
            announcements.send()
        }
    }

    func showPage() {
        if let release { openPage(release.page) }
    }

    private static func message(for error: Error) -> String {
        switch error {
        case UpdateError.damagedFile, UpdateError.wrongApp: "Pobrany plik jest nieprawidłowy"
        case is URLError: "Brak połączenia z GitHubem"
        default: "Nie udało się zainstalować"
        }
    }
}
