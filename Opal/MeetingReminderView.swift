import SwiftUI

struct MeetingReminderView: View {
    let event: CalendarEvent
    let notchHeight: CGFloat
    let onJoin: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "video.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(event.color.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            TimelineView(.periodic(from: event.start, by: 1)) { context in
                VStack(alignment: .leading, spacing: 1) {
                    Text(event.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(detail(at: context.date))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button(action: onJoin) {
                Text("Dołącz")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 32)
                    .background(Color.joinAccent, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.press)
            .fixedSize()
            ControlButton(symbol: "xmark", label: "Zamknij przypomnienie", size: 11, frame: 26, action: onDismiss)
        }
        .padding(.leading, 30)
        .padding(.trailing, 24)
        .frame(height: IslandMetrics.reminderHeight)
        .padding(.top, notchHeight)
        .frame(width: IslandMetrics.reminderWidth)
    }

    private func detail(at date: Date) -> String {
        let time: String
        switch event.status(at: date) {
        case .soon(let minutes): time = "Za \(minutes) min"
        case .now: time = "Teraz"
        case .past: time = "Zakończone"
        case .later: time = event.start.formatted(.dateTime.hour().minute().locale(.polish))
        }
        return event.meeting.map { "\(time) · \($0.service.rawValue)" } ?? time
    }
}

extension Color {
    static let joinAccent = Color(red: 0.16, green: 0.68, blue: 0.33)
}
