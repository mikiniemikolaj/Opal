import AppKit
import Combine

@MainActor
final class TimerModel: ObservableObject {
    static let minutesRange = 1...180
    private static let minutesKey = "timerMinutes"

    @Published private(set) var session: TimerSession?
    @Published private(set) var minutes: Int
    let finished = PassthroughSubject<TimerKind, Never>()
    let plan: PomodoroPlan

    private let defaults: UserDefaults
    private let playSound: () -> Void
    private var finishTask: Task<Void, Never>?

    init(plan: PomodoroPlan = PomodoroPlan(),
         defaults: UserDefaults = .standard,
         playSound: @escaping () -> Void = { NSSound(named: "Glass")?.play() }) {
        self.plan = plan
        self.defaults = defaults
        self.playSound = playSound
        let saved = defaults.integer(forKey: Self.minutesKey)
        minutes = Self.minutesRange.contains(saved) ? saved : 15
    }

    func setMinutes(_ value: Int) {
        minutes = min(max(value, Self.minutesRange.lowerBound), Self.minutesRange.upperBound)
        defaults.set(minutes, forKey: Self.minutesKey)
    }

    func increaseMinutes() {
        setMinutes(minutes < 10 ? minutes + 1 : (minutes / 5 + 1) * 5)
    }

    func decreaseMinutes() {
        setMinutes(minutes <= 10 ? minutes - 1 : (minutes - 1) / 5 * 5)
    }

    func startCountdown() {
        begin(TimerSession(kind: .countdown, duration: TimeInterval(minutes * 60)))
    }

    func startPomodoro() {
        begin(plan.firstSession)
    }

    func toggle() {
        guard var current = session else { return }
        if current.isRunning {
            current.pause(at: Date())
        } else {
            current.resume(at: Date())
        }
        apply(current)
    }

    func addMinute() {
        guard var current = session else { return }
        current.extend(by: 60, at: Date())
        apply(current)
    }

    func skip() {
        guard let session else { return }
        guard let next = plan.session(after: session) else { return stop() }
        begin(next)
    }

    func stop() {
        apply(nil)
    }

    private func begin(_ session: TimerSession) {
        var session = session
        session.resume(at: Date())
        apply(session)
    }

    private func apply(_ newSession: TimerSession?) {
        finishTask?.cancel()
        finishTask = nil
        session = newSession
        guard let endsAt = newSession?.endsAt else { return }
        finishTask = Task { [weak self] in
            while endsAt.timeIntervalSinceNow > 0 {
                try? await Task.sleep(for: .seconds(max(endsAt.timeIntervalSinceNow, 0.01)))
                guard !Task.isCancelled else { return }
            }
            self?.finish()
        }
    }

    private func finish() {
        guard let done = session else { return }
        let next = plan.session(after: done)
        if done.kind == .focus, let next {
            begin(next)
        } else {
            apply(next)
        }
        playSound()
        finished.send(done.kind)
    }
}
