import AppKit
import Combine

@MainActor
final class ClipboardModel: ObservableObject {
    private static let enabledKey = "clipboardEnabled"
    private static let itemLimit = 30
    private static let imageLimit = 6

    @Published private(set) var isEnabled: Bool
    @Published private(set) var isAllowed: Bool
    @Published private(set) var items: [ClipboardItem] = []
    @Published private(set) var copiedID: UUID?

    private let pasteboard: NSPasteboard
    private let defaults: UserDefaults
    private let readAccess: () -> Bool
    private let frontmostApp: () -> String?
    private var lastChange: Int
    private var timer: Timer?
    private var copiedTask: Task<Void, Never>?

    init(pasteboard: NSPasteboard = .general,
         defaults: UserDefaults = .standard,
         readAccess: @escaping () -> Bool = ClipboardModel.hasFullAccess,
         frontmostApp: @escaping () -> String? = { NSWorkspace.shared.frontmostApplication?.bundleIdentifier }) {
        self.pasteboard = pasteboard
        self.defaults = defaults
        self.readAccess = readAccess
        self.frontmostApp = frontmostApp
        isEnabled = defaults.bool(forKey: Self.enabledKey)
        isAllowed = readAccess()
        lastChange = pasteboard.changeCount
    }

    func start() {
        guard isEnabled, timer == nil else { return }
        lastChange = pasteboard.changeCount
        let timer = Timer(timeInterval: 0.7, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        timer.tolerance = 0.3
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func enable() {
        isEnabled = true
        defaults.set(true, forKey: Self.enabledKey)
        refreshAccess()
        if !isAllowed {
            _ = pasteboard.string(forType: .string)
            refreshAccess()
        }
        start()
    }

    func disable() {
        isEnabled = false
        defaults.set(false, forKey: Self.enabledKey)
        timer?.invalidate()
        timer = nil
        clear()
    }

    func refreshAccess() {
        let allowed = readAccess()
        if isAllowed != allowed { isAllowed = allowed }
    }

    func check() {
        guard pasteboard.changeCount != lastChange else { return }
        lastChange = pasteboard.changeCount
        refreshAccess()
        guard isEnabled, isAllowed,
              !ClipboardRules.isPrivate(types: pasteboard.types ?? [], sourceApp: frontmostApp()),
              let content = ClipboardRules.read(pasteboard) else { return }
        add(ClipboardItem(content: content))
    }

    func copy(_ item: ClipboardItem) {
        pasteboard.clearContents()
        switch item.content {
        case .text(let text): pasteboard.setString(text, forType: .string)
        case .image(let data, let type): pasteboard.setData(data, forType: type)
        case .files(let urls): pasteboard.writeObjects(urls as [NSURL])
        }
        lastChange = pasteboard.changeCount
        copiedID = item.id
        copiedTask?.cancel()
        copiedTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            self?.copiedID = nil
        }
    }

    func remove(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
    }

    func clear() {
        items = []
    }

    private func add(_ item: ClipboardItem) {
        var updated = [item] + items.filter { $0.content != item.content }
        var images = 0
        updated.removeAll { entry in
            guard entry.isImage else { return false }
            images += 1
            return images > Self.imageLimit
        }
        items = Array(updated.prefix(Self.itemLimit))
    }

    nonisolated static func hasFullAccess() -> Bool {
        guard #available(macOS 15.4, *) else { return true }
        return NSPasteboard.general.accessBehavior == .alwaysAllow
    }
}
