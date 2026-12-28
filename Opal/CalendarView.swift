import SwiftUI

struct CalendarView: View {
    @ObservedObject var calendar: CalendarModel

    var body: some View {
        switch calendar.access {
        case .granted: CalendarContent(calendar: calendar)
        case .notAsked:
            CalendarPrompt(text: "Zobacz tu swoje najbliższe wydarzenia", button: "Połącz kalendarz") {
                calendar.requestAccess()
            }
        case .denied:
            CalendarPrompt(text: "Opal nie ma dostępu do kalendarza", button: "Otwórz ustawienia") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }
}

private struct CalendarContent: View {
    @ObservedObject var calendar: CalendarModel

    var body: some View {
        HStack(spacing: 20) {
            DayTile(day: calendar.selectedDay) { calendar.showToday() }
                .frame(width: 92)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(calendar.week, id: \.self) { day in
                        WeekDayButton(day: day,
                                      isSelected: day == calendar.selectedDay,
                                      hasEvents: !calendar.events(on: day).isEmpty) {
                            calendar.selectedDay = day
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                Spacer(minLength: 0)
                EventList(events: calendar.events(on: calendar.selectedDay))
                    .frame(height: 62)
            }
        }
        .frame(height: 124)
    }
}

private struct DayTile: View {
    let day: Date
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: -2) {
                Text(day.formatted(.dateTime.weekday(.wide).locale(.polish)).uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.calendarAccent)
                    .minimumScaleFactor(0.7)
                Text(day.formatted(.dateTime.day().locale(.polish)))
                    .font(.system(size: 52, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(day.formatted(.dateTime.month(.wide).locale(.polish)))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(colors: [.white.opacity(0.14), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityHint("Wraca do dzisiaj")
    }
}

private struct WeekDayButton: View {
    let day: Date
    let isSelected: Bool
    let hasEvents: Bool
    let action: () -> Void
    @State private var isHovered = false

    private var isToday: Bool {
        CalendarModel.calendar.isDateInToday(day)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(day.formatted(.dateTime.weekday(.narrow).locale(.polish)))
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                Text(day.formatted(.dateTime.day().locale(.polish)))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? (isToday ? .white : .black) : (isToday ? Color.calendarAccent : .white))
                    .frame(width: 25, height: 25)
                    .background(isSelected ? (isToday ? Color.calendarAccent : .white) : .white.opacity(isHovered ? 0.12 : 0),
                                in: Circle())
                Circle()
                    .fill(.white.opacity(hasEvents ? 0.5 : 0))
                    .frame(width: 3, height: 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.polish)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct EventList: View {
    let events: [CalendarEvent]

    var body: some View {
        if events.isEmpty {
            Text("Brak wydarzeń")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            TimelineView(.everyMinute) { context in
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 6) {
                            ForEach(events) { event in
                                EventRow(event: event, status: event.status(at: context.date))
                            }
                        }
                    }
                    .scrollIndicators(.never)
                    .onAppear { scroll(proxy) }
                    .onChange(of: events) { scroll(proxy) }
                }
            }
        }
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        let now = Date()
        if let next = events.first(where: { !$0.isAllDay && $0.status(at: now) != .past }) {
            proxy.scrollTo(next.id, anchor: .top)
        }
    }
}

private struct EventRow: View {
    let event: CalendarEvent
    let status: EventStatus
    @Environment(\.openURL) private var openURL

    private var detail: String {
        if event.isAllDay { return "cały dzień" }
        switch status {
        case .now: return "do \(event.end.formatted(.dateTime.hour().minute().locale(.polish)))"
        case .soon(let minutes): return "za \(minutes) min"
        case .past, .later: return event.start.formatted(.dateTime.hour().minute().locale(.polish))
        }
    }

    private var isHighlighted: Bool {
        guard !event.isAllDay else { return false }
        switch status {
        case .now, .soon: return true
        case .past, .later: return false
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Capsule()
                .fill(event.color)
                .frame(width: 3, height: 15)
            Text(event.title)
                .foregroundStyle(.white)
            Spacer(minLength: 6)
            Text(detail)
                .monospacedDigit()
                .foregroundStyle(.white.opacity(isHighlighted ? 1 : 0.55))
                .layoutPriority(1)
            if isHighlighted, let meeting = event.meeting {
                Button { openURL(meeting.url) } label: {
                    Text("Dołącz")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 20)
                        .background(Color.joinAccent, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.press)
                .fixedSize()
            }
        }
        .font(.system(size: 12, weight: .medium))
        .lineLimit(1)
        .padding(.horizontal, 9)
        .frame(height: 28)
        .background(event.color.opacity(isHighlighted ? 0.38 : 0.18),
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .opacity(status == .past ? 0.45 : 1)
        .accessibilityElement(children: event.meeting == nil ? .combine : .contain)
    }
}

private struct CalendarPrompt: View {
    let text: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.8))
            Button(action: action) {
                Text(button)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 30)
                    .background(Color.calendarAccent, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.press)
        }
    }
}

extension Color {
    static let calendarAccent = Color(red: 1, green: 0.27, blue: 0.23)
}

extension Date {
    var polishDay: String {
        let text = formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.polish))
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

extension Locale {
    static let polish = Locale(identifier: "pl_PL")
}
