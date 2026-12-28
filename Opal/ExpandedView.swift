import SwiftUI

enum IslandTab: CaseIterable {
    case home
    case calendar
    case weather
    case audio

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .calendar: "calendar"
        case .weather: "cloud.sun.fill"
        case .audio: "speaker.wave.2.fill"
        }
    }

    var title: String {
        switch self {
        case .home: "Start"
        case .calendar: "Kalendarz"
        case .weather: "Pogoda"
        case .audio: "Dźwięk"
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

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(IslandTab.allCases, id: \.self) { tab in
                    TabButton(tab: tab, isSelected: model.tab == tab) {
                        model.isEditing = false
                        model.tab = tab
                    }
                }
                Spacer()
                if let state = battery.state {
                    BatteryLabel(state: state)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(height: model.metrics.notchSize.height)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 34)
        .frame(width: IslandMetrics.expandedSize.width, height: IslandMetrics.expandedSize.height)
    }

    @ViewBuilder private var content: some View {
        switch model.tab {
        case .home:
            if let track = music.track {
                MusicView(music: music, track: track)
            } else if let player = music.deniedPlayer {
                AccessView(player: player)
            } else {
                ClockView()
            }
        case .calendar:
            CalendarView(calendar: calendar)
        case .weather:
            WeatherView(model: model, weather: weather)
        case .audio:
            AudioView(audio: audio)
        }
    }
}

private struct TabButton: View {
    let tab: IslandTab
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: tab.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(isSelected ? 1 : 0.5))
                .frame(width: 30, height: 22)
                .background(.white.opacity(isSelected ? 0.18 : isHovered ? 0.1 : 0), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
