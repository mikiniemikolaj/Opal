import AppKit
import Combine

@MainActor
final class MeetingModel: ObservableObject {
    private struct Alarm {
        let key: String
        let event: CalendarEvent
        let date: Date
        let expires: Date
    }

    static let leadTime: TimeInterval = 5 * 60

    let reminders = PassthroughSubject<CalendarEvent, Never>()

    private let openLink: (URL) -> Void
    private let pause: TimeInterval
    private var events: [CalendarEvent] = []
    private var shown = Set<String>()
    private var silenced = Set<String>()
    private var lastReminder = Date.distantPast
    private var alarmTask: Task<Void, Never>?
    private var subscription: AnyCancellable?

    init(pause: TimeInterval = 15, openLink: @escaping (URL) -> Void = { NSWorkspace.shared.open($0) }) {
        self.pause = pause
        self.openLink = openLink
    }

    func start(with calendar: CalendarModel) {
        subscription = calendar.$events
            .sink { [weak self] in self?.update($0) }
    }

    func update(_ newEvents: [CalendarEvent]) {
        events = newEvents.filter { $0.meeting != nil && !$0.isAllDay }
        schedule()
    }

    func join(_ event: CalendarEvent) {
        silence(event)
        if let url = event.meeting?.url { openLink(url) }
    }

    func silence(_ event: CalendarEvent) {
        silenced.insert(event.id)
        schedule()
    }

    private func nextAlarm(at now: Date) -> Alarm? {
        events
            .filter { !silenced.contains($0.id) }
            .flatMap { event in
                [Alarm(key: "\(event.id)-soon", event: event, date: event.start - Self.leadTime, expires: event.start - 30),
                 Alarm(key: "\(event.id)-now", event: event, date: event.start, expires: min(event.start + 120, max(event.end, event.start + 1)))]
            }
            .filter { !shown.contains($0.key) && $0.expires > now }
            .min { $0.date < $1.date }
    }

    private func schedule() {
        alarmTask?.cancel()
        guard let alarm = nextAlarm(at: Date()) else { return }
        let date = max(alarm.date, lastReminder + pause)
        alarmTask = Task { [weak self] in
            while date.timeIntervalSinceNow > 0 {
                try? await Task.sleep(for: .seconds(max(date.timeIntervalSinceNow, 0.01)))
                guard !Task.isCancelled else { return }
            }
            guard !Task.isCancelled else { return }
            self?.fire(alarm)
        }
    }

    private func fire(_ alarm: Alarm) {
        if alarm.expires > Date() {
            shown.insert(alarm.key)
            lastReminder = Date()
            reminders.send(alarm.event)
        }
        schedule()
    }
}
