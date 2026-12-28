import SwiftUI

struct IslandView: View {
    @ObservedObject var model: IslandModel
    @ObservedObject var music: MusicModel
    let battery: BatteryModel
    let audio: AudioModel
    let calendar: CalendarModel
    let weather: WeatherModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var size: CGSize {
        model.metrics.islandSize(for: model.state)
    }

    private var animation: Animation? {
        reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.8)
    }

    private var shape: IslandShape {
        IslandShape(topRadius: model.state.isExpanded ? 14 : IslandShape.collapsedTopRadius,
                    bottomRadius: model.state.isExpanded ? 28 : 10)
    }

    var body: some View {
        shape
            .fill(.black)
            .overlay(alignment: .top) {
                if model.state.isExpanded {
                    ExpandedView(model: model, music: music, battery: battery, audio: audio, calendar: calendar, weather: weather)
                        .transition(.opacity)
                } else if let notice = model.state.notice {
                    BatteryNoticeView(notice: notice, height: model.metrics.notchSize.height)
                        .frame(width: size.width)
                        .transition(.opacity)
                } else if model.state.showsMusic {
                    MusicActivityView(music: music, height: model.metrics.notchSize.height)
                        .frame(width: size.width)
                        .transition(.opacity)
                }
            }
            .clipShape(shape)
            .frame(width: size.width, height: size.height)
            .shadow(color: .black.opacity(model.state.isExpanded ? 0.35 : 0), radius: 10, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(animation, value: model.state)
            .ignoresSafeArea()
            .environment(\.colorScheme, .dark)
    }
}

struct ClockView: View {
    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(spacing: 2) {
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 46, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .environment(\.locale, .polish)
    }
}
