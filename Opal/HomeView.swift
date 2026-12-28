import SwiftUI

struct HomeView: View {
    @ObservedObject var calendar: CalendarModel
    @ObservedObject var weather: WeatherModel
    let tabs: [IslandTab]
    let onOpen: (IslandTab) -> Void

    private var showsCards: Bool {
        tabs.contains(.calendar) || tabs.contains(.weather)
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            HStack(spacing: 20) {
                ClockView(date: context.date)
                    .frame(maxWidth: .infinity, alignment: showsCards ? .leading : .center)
                if showsCards {
                    VStack(spacing: 8) {
                        if tabs.contains(.calendar) { eventCard(at: context.date) }
                        if tabs.contains(.weather) { weatherCard }
                    }
                    .frame(width: 224)
                }
            }
        }
        .frame(height: 124)
    }

    @ViewBuilder private func eventCard(at date: Date) -> some View {
        if calendar.access == .granted, let event = calendar.nextEvent(after: date) {
            HomeCard(symbol: "calendar", tint: event.color, title: event.title, detail: detail(of: event, at: date)) {
                onOpen(.calendar)
            }
        } else {
            HomeCard(symbol: "calendar",
                     tint: .calendarAccent,
                     title: calendar.access == .granted ? "Brak planów" : "Kalendarz",
                     detail: calendar.access == .granted ? "Do końca tygodnia" : "Połącz, aby zobaczyć plany") {
                onOpen(.calendar)
            }
        }
    }

    @ViewBuilder private var weatherCard: some View {
        if let current = weather.weather {
            HomeCard(symbol: current.condition.symbol(isDay: current.isDay),
                     tint: current.condition.sky(isDay: current.isDay)[1],
                     title: "\(current.temperature)° \(weather.place.name)",
                     detail: current.condition.title(isDay: current.isDay)) {
                onOpen(.weather)
            }
        } else {
            HomeCard(symbol: "cloud.sun.fill",
                     tint: .gray,
                     title: weather.place.name,
                     detail: weather.hasFailed ? "Brak pogody" : "Pobieranie pogody") {
                onOpen(.weather)
            }
        }
    }

    private func detail(of event: CalendarEvent, at date: Date) -> String {
        switch event.status(at: date) {
        case .now:
            return "Teraz, do \(event.end.formatted(.dateTime.hour().minute().locale(.polish)))"
        case .soon(let minutes):
            return "Za \(minutes) min"
        case .past, .later:
            let time = event.start.formatted(.dateTime.hour().minute().locale(.polish))
            if CalendarModel.calendar.isDate(event.start, inSameDayAs: date) { return "Dzisiaj, \(time)" }
            return "\(event.start.formatted(.dateTime.weekday(.wide).locale(.polish)).capitalized), \(time)"
        }
    }
}

private struct ClockView: View {
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(date.formatted(.dateTime.hour().minute().locale(.polish)))
                .font(.system(size: 56, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(.white)
            Text(date.polishDay)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

struct HomeCard: View {
    let symbol: String
    let tint: Color
    let title: String
    let detail: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(tint.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(.white.opacity(isHovered ? 0.16 : 0.09), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
    }
}
