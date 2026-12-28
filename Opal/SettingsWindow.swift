import AppKit
import SwiftUI

@MainActor
final class SettingsWindow {
    private let settings: AppSettings
    private let clipboard: ClipboardModel
    private(set) var window: NSWindow?

    init(settings: AppSettings, clipboard: ClipboardModel) {
        self.settings = settings
        self.clipboard = clipboard
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        NSApplication.shared.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings, clipboard: clipboard)))
        window.title = "Ustawienia Opal"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
