import Combine
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    private enum Key {
        static let theme = "islandTheme"
        static let customColors = "customThemeColors"
        static let tabOrder = "tabOrder"
        static let hiddenTabs = "hiddenTabs"
        static let music = "showsMusicActivity"
        static let islandLyrics = "showsIslandLyrics"
        static let fullScreen = "hidesInFullScreen"
        static let battery = "showsBatteryNotices"
        static let timer = "showsTimerNotices"
        static let headphones = "showsHeadphones"
        static let meetings = "showsMeetingReminders"
        static let weatherAlerts = "showsWeatherAlerts"
    }

    @Published var theme: IslandTheme {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }
    @Published var customColors: [ThemeColor] {
        didSet { defaults.set(customColors.map(\.hex), forKey: Key.customColors) }
    }
    @Published private(set) var tabOrder: [IslandTab] {
        didSet { defaults.set(tabOrder.map(\.rawValue), forKey: Key.tabOrder) }
    }
    @Published private var hiddenTabs: Set<IslandTab> {
        didSet { defaults.set(hiddenTabs.map(\.rawValue).sorted(), forKey: Key.hiddenTabs) }
    }
    @Published var showsMusicActivity: Bool {
        didSet { defaults.set(showsMusicActivity, forKey: Key.music) }
    }
    @Published var showsIslandLyrics: Bool {
        didSet { defaults.set(showsIslandLyrics, forKey: Key.islandLyrics) }
    }
    @Published var hidesInFullScreen: Bool {
        didSet { defaults.set(hidesInFullScreen, forKey: Key.fullScreen) }
    }
    @Published var showsBatteryNotices: Bool {
        didSet { defaults.set(showsBatteryNotices, forKey: Key.battery) }
    }
    @Published var showsTimerNotices: Bool {
        didSet { defaults.set(showsTimerNotices, forKey: Key.timer) }
    }
    @Published var showsHeadphones: Bool {
        didSet { defaults.set(showsHeadphones, forKey: Key.headphones) }
    }
    @Published var showsMeetingReminders: Bool {
        didSet { defaults.set(showsMeetingReminders, forKey: Key.meetings) }
    }
    @Published var showsWeatherAlerts: Bool {
        didSet { defaults.set(showsWeatherAlerts, forKey: Key.weatherAlerts) }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Key.fullScreen: true, Key.music: true, Key.battery: true, Key.timer: true, Key.headphones: true, Key.meetings: true, Key.weatherAlerts: true])
        theme = defaults.string(forKey: Key.theme).flatMap(IslandTheme.init) ?? .black
        let savedColors = (defaults.stringArray(forKey: Key.customColors) ?? []).compactMap(ThemeColor.init(hex:))
        customColors = savedColors.count == ThemeColor.defaults.count ? savedColors : ThemeColor.defaults
        tabOrder = Self.completeOrder(defaults.stringArray(forKey: Key.tabOrder) ?? [])
        hiddenTabs = Set((defaults.stringArray(forKey: Key.hiddenTabs) ?? []).compactMap(IslandTab.init)).subtracting([.home])
        showsMusicActivity = defaults.bool(forKey: Key.music)
        showsIslandLyrics = defaults.bool(forKey: Key.islandLyrics)
        hidesInFullScreen = defaults.bool(forKey: Key.fullScreen)
        showsBatteryNotices = defaults.bool(forKey: Key.battery)
        showsTimerNotices = defaults.bool(forKey: Key.timer)
        showsHeadphones = defaults.bool(forKey: Key.headphones)
        showsMeetingReminders = defaults.bool(forKey: Key.meetings)
        showsWeatherAlerts = defaults.bool(forKey: Key.weatherAlerts)
    }

    func colors(of theme: IslandTheme) -> [Color] {
        theme == .custom ? customColors.map(\.backdrop) : theme.colors
    }

    var visibleTabs: [IslandTab] {
        tabOrder.filter(isVisible)
    }

    func isVisible(_ tab: IslandTab) -> Bool {
        !hiddenTabs.contains(tab)
    }

    func setVisible(_ visible: Bool, for tab: IslandTab) {
        guard tab != .home else { return }
        if visible {
            hiddenTabs.remove(tab)
        } else {
            hiddenTabs.insert(tab)
        }
    }

    func canMove(_ tab: IslandTab, by offset: Int) -> Bool {
        tabOrder.firstIndex(of: tab).map { tabOrder.indices.contains($0 + offset) } ?? false
    }

    func move(_ tab: IslandTab, by offset: Int) {
        guard canMove(tab, by: offset), let index = tabOrder.firstIndex(of: tab) else { return }
        var order = tabOrder
        order.swapAt(index, index + offset)
        tabOrder = order
    }

    private static func completeOrder(_ saved: [String]) -> [IslandTab] {
        var order: [IslandTab] = []
        for tab in saved.compactMap(IslandTab.init) + IslandTab.allCases where !order.contains(tab) {
            order.append(tab)
        }
        return order
    }
}
