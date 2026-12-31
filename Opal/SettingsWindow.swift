import AppKit
import SwiftUI

@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    private let settings: AppSettings
    private let music: MusicModel
    private let weather: WeatherModel
    private let clipboard: ClipboardModel
    private let loginItem: LoginItem
    private let updates: UpdateModel
    private(set) var window: NSWindow?

    init(settings: AppSettings, music: MusicModel, weather: WeatherModel, clipboard: ClipboardModel, loginItem: LoginItem, updates: UpdateModel) {
        self.settings = settings
        self.music = music
        self.weather = weather
        self.clipboard = clipboard
        self.loginItem = loginItem
        self.updates = updates
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
        if NSColorPanel.sharedColorPanelExists { NSColorPanel.shared.close() }
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    private func makeWindow() -> NSWindow {
        let content = SettingsView(settings: settings, music: music, weather: weather, clipboard: clipboard, loginItem: loginItem, updates: updates)
        let hosting = NSHostingController(rootView: content)
        hosting.sizingOptions = []
        let window = NSWindow(contentViewController: hosting)
        window.title = "Opal"
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.setContentSize(SettingsView.size)
        window.center()
        return window
    }
}
