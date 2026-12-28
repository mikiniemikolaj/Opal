import AppKit
import Combine

@MainActor
final class FullScreenMonitor: ObservableObject {
    @Published private(set) var isFullScreen = false

    private let read: @MainActor () -> Bool
    private var subscriptions = Set<AnyCancellable>()

    init(read: @escaping @MainActor () -> Bool = FullScreenMonitor.islandScreenIsFullScreen) {
        self.read = read
    }

    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.publisher(for: NSWorkspace.activeSpaceDidChangeNotification)
            .merge(with: workspace.publisher(for: NSWorkspace.didActivateApplicationNotification),
                   workspace.publisher(for: NSWorkspace.didWakeNotification),
                   NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &subscriptions)
        refresh()
    }

    func refresh() {
        let current = read()
        if isFullScreen != current { isFullScreen = current }
    }

    static func islandScreenIsFullScreen() -> Bool {
        guard let screen = IslandMetrics.islandScreen else { return false }
        return DisplaySpaces.isFullScreen(screen)
    }
}

@MainActor
enum DisplaySpaces {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias CopySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?

    private static let fullScreenType = 4

    private static let copySpaces: (() -> [[String: Any]])? = {
        guard let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
              let connection = dlsym(library, "SLSMainConnectionID"),
              let copy = dlsym(library, "SLSCopyManagedDisplaySpaces") else { return nil }
        let mainConnection = unsafeBitCast(connection, to: MainConnection.self)
        let copySpaces = unsafeBitCast(copy, to: CopySpaces.self)
        return { copySpaces(mainConnection())?.takeRetainedValue() as? [[String: Any]] ?? [] }
    }()

    static func isFullScreen(_ screen: NSScreen) -> Bool {
        isFullScreen(displayID: identifier(of: screen), in: copySpaces?() ?? [])
    }

    static func isFullScreen(displayID: String?, in displays: [[String: Any]]) -> Bool {
        let display = displays.first { $0["Display Identifier"] as? String == displayID }
            ?? displays.first { $0["Display Identifier"] as? String == "Main" }
        let space = display?["Current Space"] as? [String: Any]
        return space?["type"] as? Int == fullScreenType
    }

    private static func identifier(of screen: NSScreen) -> String? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }
}
