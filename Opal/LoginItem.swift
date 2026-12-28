import Combine
import Foundation
import ServiceManagement

@MainActor
final class LoginItem: ObservableObject {
    @Published private(set) var status = SMAppService.mainApp.status

    let isInstalled = isInstalled(at: Bundle.main.bundleURL)

    var isOn: Bool {
        status == .enabled || status == .requiresApproval
    }

    func setOn(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Opal: %@", error.localizedDescription)
        }
        refresh()
    }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    nonisolated static func isInstalled(at url: URL) -> Bool {
        let folders = FileManager.default.urls(for: .applicationDirectory, in: [.localDomainMask, .userDomainMask])
        let parent = url.resolvingSymlinksInPath().deletingLastPathComponent().path
        return folders.contains { $0.resolvingSymlinksInPath().path == parent }
    }
}
