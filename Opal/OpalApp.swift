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
            Button("Ustawienia…") {
                delegate.settingsWindow.show()
            }
            .keyboardShortcut(",")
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
    private let timer = TimerModel()
    private let meetings = MeetingModel()
    private let settings = AppSettings()
    private let headphones = HeadphonesModel()
    private let clipboard = ClipboardModel()
    private let fullScreen = FullScreenMonitor()
    private let loginItem = LoginItem()
    private(set) lazy var settingsWindow = SettingsWindow(settings: settings, clipboard: clipboard, loginItem: loginItem)
    private var island: IslandController?
    private var lockScreen: LockScreenController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOtherCopies()
        loginItem.enableByDefault()
        island = IslandController(music: music, battery: battery, audio: audio, calendar: calendar, weather: weather, timer: timer, meetings: meetings, settings: settings, headphones: headphones, clipboard: clipboard, lyrics: lyrics, fullScreen: fullScreen)
        lockScreen = LockScreenController(music: music, lyrics: lyrics)
        lockScreen?.start()
        music.start()
        fullScreen.start()
        battery.start()
        clipboard.start()
        headphones.start(with: audio)
        meetings.start(with: calendar)
        calendar.start()
    }

    private func quitOtherCopies() {
        guard let identifier = Bundle.main.bundleIdentifier else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
            .filter { $0 != .current }
            .forEach { $0.terminate() }
    }
}
