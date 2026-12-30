import Combine
import Foundation
import ServiceManagement

struct LoginService {
    var status: () -> SMAppService.Status = { SMAppService.mainApp.status }
    var register: () throws -> Void = { try SMAppService.mainApp.register() }
    var unregister: () throws -> Void = { try SMAppService.mainApp.unregister() }
}

@MainActor
final class LoginItem: ObservableObject {
    private static let decidedKey = "loginItemDecided"

    @Published private(set) var status: SMAppService.Status
    let isInstalled: Bool

    private let service: LoginService
    private let defaults: UserDefaults

    init(isInstalled: Bool = LoginItem.isInstalled(at: Bundle.main.bundleURL),
         service: LoginService = LoginService(),
         defaults: UserDefaults = .standard) {
        self.isInstalled = isInstalled
        self.service = service
        self.defaults = defaults
        status = service.status()
    }

    var isOn: Bool {
        status == .enabled || status == .requiresApproval
    }

    func enableByDefault() {
        guard isInstalled, !defaults.bool(forKey: Self.decidedKey) else { return }
        if !isOn { apply(true) }
        if isOn { defaults.set(true, forKey: Self.decidedKey) }
    }

    func setOn(_ on: Bool) {
        defaults.set(true, forKey: Self.decidedKey)
        apply(on)
    }

    func refresh() {
        status = service.status()
    }

    private func apply(_ on: Bool) {
        do {
            if on {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            NSLog("Opal: %@", error.localizedDescription)
        }
        refresh()
    }

    nonisolated static func isInstalled(at url: URL) -> Bool {
        let folders = FileManager.default.urls(for: .applicationDirectory, in: [.localDomainMask, .userDomainMask])
        let parent = url.resolvingSymlinksInPath().deletingLastPathComponent().path
        return folders.contains { $0.resolvingSymlinksInPath().path == parent }
    }
}
