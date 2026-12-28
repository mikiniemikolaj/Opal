import EventKit
import SwiftUI

struct CalendarEvent: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let color: Color
    var meeting: MeetingLink?

    func occurs(on day: Date, calendar: Calendar) -> Bool {
        let dayStart = calendar.startOfDay(for: day)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return false }
        return start < dayEnd && (end > dayStart || (start == end && start >= dayStart))
    }

    func status(at date: Date) -> EventStatus {
        if end <= date { return .past }
        if start <= date { return .now }
        let minutes = Int((start.timeIntervalSince(date) / 60).rounded(.up))
        return minutes <= 60 ? .soon(minutes) : .later
    }
}

enum EventStatus: Equatable {
    case past
    case now
    case soon(Int)
    case later
}

extension CalendarEvent {
    init(_ event: EKEvent) {
        id = "\(event.calendarItemIdentifier)-\(event.startDate.timeIntervalSinceReferenceDate)"
        title = event.title?.isEmpty == false ? event.title : "Bez tytułu"
        start = event.startDate
        end = event.endDate
        isAllDay = event.isAllDay
        color = event.calendar.map { Color(nsColor: $0.color) } ?? .gray
        meeting = MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes])
    }
}

enum CalendarAccess {
    case notAsked
    case granted
    case denied

    static var current: CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .notAsked
        default: .denied
        }
    }
}
