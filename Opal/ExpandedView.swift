import SwiftUI

enum IslandTab: String, CaseIterable {
    case home
    case calendar
    case weather
    case audio
    case timer
    case clipboard

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .calendar: "calendar"
        case .weather: "cloud.sun.fill"
        case .audio: "speaker.wave.2.fill"
        case .timer: "timer"
        case .clipboard: "doc.on.clipboard.fill"
        }
    }

    var title: String {
        switch self {
        case .home: "Start"
        case .calendar: "Kalendarz"
        case .weather: "Pogoda"
        case .audio: "Dźwięk"
        case .timer: "Minutnik"
        case .clipboard: "Schowek"
        }
    }
}

struct ExpandedView: View {
    @ObservedObject var model: IslandModel
    @ObservedObject var music: MusicModel
    @ObservedObject var battery: BatteryModel
    let audio: AudioModel
    let calendar: CalendarModel
    let weather: WeatherModel
    let timer: TimerModel
    @ObservedObject var settings: AppSettings
    let headphones: HeadphonesModel
    let clipboard: ClipboardModel
    let lyrics: LyricsModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var tabs

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                tabRow(settings.visibleTabs.prefix(model.metrics.tabsBeforeNotch))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Color.clear
                    .frame(width: model.metrics.notchSize.width)
                HStack(spacing: 0) {
                    tabRow(settings.visibleTabs.dropFirst(model.metrics.tabsBeforeNotch))
                    Spacer(minLength: 4)
                    if let state = battery.state {
                        BatteryLabel(state: state)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                            .fixedSize()
                    }
                    ControlButton(symbol: "gearshape.fill", label: "Otwórz okno Opala", size: 12, frame: 24) {
                        model.settingsRequests.send()
                    }
                    .padding(.leading, 6)
                    .padding(.trailing, -6)
                }
                .padding(.leading, 4)
                .frame(maxWidth: .infinity)
            }
            .frame(height: model.metrics.notchSize.height)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(model.tab)
                .transition(.blurReplace)
        }
        .padding(.horizontal, IslandMetrics.expandedPadding)
        .frame(width: model.metrics.expandedSize.width, height: model.metrics.expandedSize.height)
        .background {
            ZStack {
                ThemeBackdrop(theme: settings.theme)
                    .opacity(showsCover ? 0 : 1)
                CoverBackdrop(cover: music.cover, isVivid: settings.theme == .cover)
                    .opacity(showsCover ? 1 : 0)
            }
        }
        .onChange(of: settings.visibleTabs, initial: true) {
            if !settings.visibleTabs.contains(model.tab) { model.tab = .home }
        }
    }

    private func tabRow(_ items: ArraySlice<IslandTab>) -> some View {
        HStack(spacing: IslandMetrics.tabSpacing) {
            ForEach(items, id: \.self) { tab in
                TabButton(tab: tab, isSelected: model.tab == tab, namespace: tabs) { open(tab) }
            }
        }
    }

    private var showsCover: Bool {
        (model.tab == .home || settings.theme == .cover) && music.track != nil && music.cover != nil
    }

    private func open(_ tab: IslandTab) {
        model.isEditing = false
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
            model.tab = tab
        }
    }

    @ViewBuilder private var content: some View {
        switch model.tab {
        case .home:
            if let track = music.track {
                MusicView(music: music, lyrics: lyrics, settings: settings, track: track)
            } else if let player = music.deniedPlayer {
                AccessView(player: player)
            } else {
                HomeView(calendar: calendar, weather: weather, tabs: settings.visibleTabs, onOpen: open)
            }
        case .calendar:
            CalendarView(calendar: calendar)
        case .weather:
            WeatherView(model: model, weather: weather)
        case .audio:
            AudioView(audio: audio, headphones: headphones)
        case .timer:
            TimerView(timer: timer)
        case .clipboard:
            ClipboardView(clipboard: clipboard)
        }
    }
}

private struct TabButton: View {
    let tab: IslandTab
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: tab.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(isSelected ? 1 : 0.5))
                .frame(width: IslandMetrics.tabWidth, height: 22)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(.white.opacity(0.18))
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    } else if isHovered {
                        Capsule()
                            .fill(.white.opacity(0.1))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
