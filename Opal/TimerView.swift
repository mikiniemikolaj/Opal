import SwiftUI

struct TimerView: View {
    @ObservedObject var timer: TimerModel

    var body: some View {
        Group {
            if let session = timer.session {
                RunningTimerView(timer: timer, session: session)
                    .transition(.blurReplace)
            } else {
                TimerSetupView(timer: timer)
                    .transition(.blurReplace)
            }
        }
        .frame(height: 124)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: timer.session == nil)
    }
}

private struct TimerSetupView: View {
    @ObservedObject var timer: TimerModel

    var body: some View {
        HStack(spacing: 20) {
            VStack(spacing: 10) {
                HStack(spacing: 6) {
                    ControlButton(symbol: "minus", label: "Krócej", size: 15) { timer.decreaseMinutes() }
                        .disabled(timer.minutes == TimerModel.minutesRange.lowerBound)
                    Text("\(timer.minutes):00")
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(timer.minutes)))
                        .animation(.snappy(duration: 0.25), value: timer.minutes)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("\(timer.minutes) min")
                    ControlButton(symbol: "plus", label: "Dłużej", size: 15) { timer.increaseMinutes() }
                        .disabled(timer.minutes == TimerModel.minutesRange.upperBound)
                }
                HStack(spacing: 6) {
                    ForEach([5, 10, 15, 30, 60], id: \.self) { minutes in
                        PresetButton(minutes: minutes, isSelected: timer.minutes == minutes) {
                            timer.setMinutes(minutes)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: 8) {
                HomeCard(symbol: "play.fill",
                         tint: TimerKind.countdown.color,
                         title: "Start",
                         detail: "Minutnik na \(timer.minutes) min") { timer.startCountdown() }
                HomeCard(symbol: TimerKind.focus.symbol,
                         tint: TimerKind.focus.color,
                         title: "Pomodoro",
                         detail: "\(Int(timer.plan.focus / 60)) min pracy, \(Int(timer.plan.shortBreak / 60)) przerwy") { timer.startPomodoro() }
            }
            .frame(width: 214)
        }
    }
}

private struct RunningTimerView: View {
    @ObservedObject var timer: TimerModel
    let session: TimerSession

    private var isPomodoro: Bool {
        session.kind != .countdown
    }

    private var detail: String {
        let state = session.endsAt.map { "Koniec o \($0.formatted(.dateTime.hour().minute().locale(.polish)))" } ?? "Wstrzymane"
        return isPomodoro ? "Runda \(session.round) z \(timer.plan.rounds) · \(state)" : state
    }

    var body: some View {
        HStack(spacing: 26) {
            TimerClock(session: session) { date in
                ZStack {
                    TimerRing(fraction: session.fraction(at: date), color: session.kind.color, lineWidth: 8)
                        .animation(.linear(duration: 0.3), value: session.fraction(at: date))
                    Text(session.label(at: date))
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(session.isRunning ? 1 : 0.6))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 14)
                }
            }
            .frame(width: 112, height: 112)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Label(session.kind.title, systemImage: session.kind.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(session.kind.color)
                    Text(detail)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .lineLimit(1)
                HStack(spacing: 8) {
                    PillButton(symbol: session.isRunning ? "pause.fill" : "play.fill",
                              title: session.isRunning ? "Pauza" : "Wznów",
                               isProminent: true) { timer.toggle() }
                    if isPomodoro {
                        PillButton(symbol: "forward.end.fill", title: "Pomiń") { timer.skip() }
                    } else {
                        PillButton(symbol: "plus", title: "1 min") { timer.addMinute() }
                    }
                    PillButton(symbol: "xmark", title: "Zakończ") { timer.stop() }
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct PresetButton: View {
    let minutes: Int
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text("\(minutes)")
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(isSelected ? .black : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 26)
                .background(.white.opacity(isSelected ? 1 : isHovered ? 0.2 : 0.1), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityLabel("\(minutes) min")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct PillButton: View {
    let symbol: String
    let title: String
    var isProminent = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .bold))
                Text(title)
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isProminent ? .black : .white)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(.white.opacity(isProminent ? (isHovered ? 0.85 : 1) : (isHovered ? 0.22 : 0.12)), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .fixedSize()
    }
}
