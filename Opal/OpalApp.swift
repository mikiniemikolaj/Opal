import SwiftUI

@main
struct OpalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Opal", systemImage: "rectangle.topthird.inset.filled") {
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
    private let battery = BatteryModel()
    private let audio = AudioModel()
    private let calendar = CalendarModel()
    private let weather = WeatherModel()
    private var island: IslandController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        island = IslandController(music: music, battery: battery, audio: audio, calendar: calendar, weather: weather)
        music.start()
        battery.start()
        audio.start()
        calendar.start()
    }
}
