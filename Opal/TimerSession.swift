import Foundation

enum TimerKind: Equatable {
    case countdown
    case focus
    case shortBreak
    case longBreak

    var title: String {
        switch self {
        case .countdown: "Minutnik"
        case .focus: "Skupienie"
        case .shortBreak: "Przerwa"
        case .longBreak: "Długa przerwa"
        }
    }

    var symbol: String {
        switch self {
        case .countdown: "timer"
        case .focus: "brain.head.profile"
        case .shortBreak, .longBreak: "cup.and.saucer.fill"
        }
    }
}

struct TimerSession: Equatable {
    let kind: TimerKind
    var round = 1
    private(set) var duration: TimeInterval
    private(set) var endsAt: Date?
    private var pausedRemaining: TimeInterval

    init(kind: TimerKind, round: Int = 1, duration: TimeInterval) {
        self.kind = kind
        self.round = round
        self.duration = duration
        pausedRemaining = duration
    }

    var isRunning: Bool {
        endsAt != nil
    }

    func remaining(at date: Date) -> TimeInterval {
        guard let endsAt else { return pausedRemaining }
        return min(max(endsAt.timeIntervalSince(date), 0), duration)
    }

    func fraction(at date: Date) -> Double {
        duration > 0 ? remaining(at: date) / duration : 0
    }

    func label(at date: Date) -> String {
        Self.label(for: remaining(at: date))
    }

    static func label(for time: TimeInterval) -> String {
        let seconds = max(Int((time - 0.05).rounded(.up)), 0)
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    mutating func resume(at date: Date) {
        guard endsAt == nil else { return }
        endsAt = date.addingTimeInterval(pausedRemaining)
    }

    mutating func pause(at date: Date) {
        guard endsAt != nil else { return }
        pausedRemaining = remaining(at: date)
        endsAt = nil
    }

    mutating func extend(by time: TimeInterval, at date: Date) {
        let left = remaining(at: date) + time
        duration = max(duration, left)
        if endsAt == nil {
            pausedRemaining = left
        } else {
            endsAt = date.addingTimeInterval(left)
        }
    }
}

struct PomodoroPlan {
    var focus: TimeInterval = 25 * 60
    var shortBreak: TimeInterval = 5 * 60
    var longBreak: TimeInterval = 15 * 60
    var rounds = 4

    var firstSession: TimerSession {
        TimerSession(kind: .focus, duration: focus)
    }

    func session(after session: TimerSession) -> TimerSession? {
        switch session.kind {
        case .countdown:
            nil
        case .focus where session.round < rounds:
            TimerSession(kind: .shortBreak, round: session.round, duration: shortBreak)
        case .focus:
            TimerSession(kind: .longBreak, round: session.round, duration: longBreak)
        case .shortBreak:
            TimerSession(kind: .focus, round: session.round + 1, duration: focus)
        case .longBreak:
            firstSession
        }
    }
}
