import Combine
import SwiftUI

@main
struct OpalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    @AppStorage(LockScreenController.enabledKey) private var showsLockScreenMusic = true
    @AppStorage(LockScreenStyle.key) private var lockScreenStyle = LockScreenStyle.classic

    var body: some Scene {
        MenuBarExtra("Opal", systemImage: "rectangle.topthird.inset.filled") {
            Toggle("Muzyka na ekranie blokady", isOn: $showsLockScreenMusic)
            Picker("Styl ekranu blokady", selection: $lockScreenStyle) {
                ForEach(LockScreenStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .disabled(!showsLockScreenMusic)
            Divider()
            Button("Otwórz okno Opala") {
                delegate.settingsWindow.show()
            }
            .keyboardShortcut(",")
            UpdateMenu(updates: delegate.updates)
            Button("Zakończ Opal") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let music = MusicModel()
    private let lyrics = LyricsModel()
    private let battery = BatteryModel()
    private let audio = AudioModel()
    private let calendar = CalendarModel()
    private let weather = WeatherModel()
    private let weatherAlerts = WeatherAlertModel()
    private let timer = TimerModel()
    private let meetings = MeetingModel()
    private let settings = AppSettings()
    private let headphones = HeadphonesModel()
    private let clipboard = ClipboardModel()
    private let fullScreen = FullScreenMonitor()
    private let loginItem = LoginItem()
    let updates = UpdateModel()
    private(set) lazy var settingsWindow = SettingsWindow(settings: settings, music: music, weather: weather, clipboard: clipboard, loginItem: loginItem, updates: updates)
    private var island: IslandController?
    private var settingsRequest: AnyCancellable?
    private var lockScreen: LockScreenController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOtherCopies()
        loginItem.enableByDefault()
        loginItem.renewAfterUpdate(to: updates.version.description)
        island = IslandController(music: music, battery: battery, audio: audio, calendar: calendar, weather: weather, timer: timer, meetings: meetings, settings: settings, headphones: headphones, clipboard: clipboard, lyrics: lyrics, fullScreen: fullScreen, updates: updates, alerts: weatherAlerts)
        settingsRequest = island?.model.settingsRequests.sink { [weak self] in self?.settingsWindow.show() }
        lockScreen = LockScreenController(music: music, lyrics: lyrics)
        lockScreen?.start()
        music.start()
        fullScreen.start()
        battery.start()
        clipboard.start()
        headphones.start(with: audio)
        meetings.start(with: calendar)
        calendar.start()
        updates.start()
        weatherAlerts.start(with: weather, settings: settings)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settingsWindow.show()
        return false
    }

    private func quitOtherCopies() {
        guard let identifier = Bundle.main.bundleIdentifier else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
            .filter { $0 != .current }
            .forEach { $0.terminate() }
    }
}
