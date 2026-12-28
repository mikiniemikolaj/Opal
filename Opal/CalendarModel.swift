import AppKit
import Combine
import EventKit

@MainActor
final class CalendarModel: ObservableObject {
    @Published private(set) var access: CalendarAccess
    @Published private(set) var week: [Date] = []
    @Published private(set) var events: [CalendarEvent] = []
    @Published var selectedDay: Date

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "pl_PL")
        calendar.firstWeekday = 2
        return calendar
    }()

    private let store: EKEventStore
    private let readAccess: () -> CalendarAccess
    private let loadEvents: (DateInterval) async -> [CalendarEvent]
    private var subscriptions = Set<AnyCancellable>()
    private var loadTask: Task<Void, Never>?

    init(readAccess: @escaping () -> CalendarAccess = { .current },
         loadEvents: ((DateInterval) async -> [CalendarEvent])? = nil) {
        let store = EKEventStore()
        self.store = store
        self.readAccess = readAccess
        self.loadEvents = loadEvents ?? { await Self.events(in: $0, from: store) }
        access = readAccess()
        selectedDay = Self.calendar.startOfDay(for: Date())
    }

    func start() {
        NotificationCenter.default.publisher(for: .EKEventStoreChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.showToday() }
            .store(in: &subscriptions)
        refresh()
    }

    func showToday() {
        selectedDay = Self.calendar.startOfDay(for: Date())
        refresh()
    }

    func refresh() {
        access = readAccess()
        guard let interval = Self.calendar.dateInterval(of: .weekOfYear, for: Date()) else { return }
        let days = (0..<7).compactMap { Self.calendar.date(byAdding: .day, value: $0, to: interval.start) }
        if week != days { week = days }
        loadTask?.cancel()
        guard access == .granted else {
            events = []
            return
        }
        loadTask = Task {
            let loaded = await loadEvents(interval)
            guard !Task.isCancelled, events != loaded else { return }
            events = loaded
        }
    }

    func requestAccess() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        Task {
            _ = try? await store.requestFullAccessToEvents()
            refresh()
        }
    }

    func events(on day: Date) -> [CalendarEvent] {
        events.filter { $0.occurs(on: day, calendar: Self.calendar) }
    }

    func nextEvent(after date: Date) -> CalendarEvent? {
        events.filter { !$0.isAllDay && $0.end > date }.min { $0.start < $1.start }
    }

    nonisolated private static func events(in interval: DateInterval, from store: EKEventStore) async -> [CalendarEvent] {
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: nil)
        return store.events(matching: predicate)
            .map(CalendarEvent.init)
            .sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.title) < ($1.isAllDay ? 0 : 1, $1.start, $1.title) }
    }
}
