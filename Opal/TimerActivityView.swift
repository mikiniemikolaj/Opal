import SwiftUI

struct TimerActivityView: View {
    @ObservedObject var timer: TimerModel
    @ObservedObject var music: MusicModel
    let showsMusic: Bool
    let height: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if showsMusic {
                    ArtworkView(image: music.cover?.image, cornerRadius: 6, symbolSize: 11)
                        .frame(width: height - 10, height: height - 10)
                } else if let session = timer.session {
                    TimerClock(session: session) { date in
                        TimerRing(fraction: session.fraction(at: date), color: session.kind.color, lineWidth: 3)
                            .frame(width: 16, height: 16)
                    }
                }
            }
            .frame(width: IslandMetrics.timerWidth)
            Spacer(minLength: 0)
            Group {
                if let session = timer.session {
                    TimerClock(session: session) { date in
                        Text(session.label(at: date))
                            .foregroundStyle(session.kind.color.opacity(session.isRunning ? 1 : 0.5))
                    }
                }
            }
            .frame(width: IslandMetrics.timerWidth)
        }
        .font(.system(size: 12, weight: .semibold))
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, IslandShape.collapsedTopRadius)
        .frame(height: height)
    }
}

struct TimerNoticeView: View {
    let kind: TimerKind
    let height: CGFloat

    private var message: String {
        switch kind {
        case .countdown: "Koniec"
        case .focus: "Przerwa"
        case .shortBreak, .longBreak: "Do pracy"
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(kind.title)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.8)
                .frame(width: IslandMetrics.noticeWidth)
            Spacer(minLength: 0)
            Label(message, systemImage: "bell.fill")
                .labelStyle(.titleAndIcon)
                .foregroundStyle(kind.color)
                .frame(width: IslandMetrics.noticeWidth)
        }
        .font(.system(size: 12, weight: .semibold))
        .lineLimit(1)
        .padding(.horizontal, IslandShape.collapsedTopRadius)
        .frame(height: height)
    }
}

struct TimerClock<Content: View>: View {
    let session: TimerSession
    @ViewBuilder let content: (Date) -> Content

    var body: some View {
        if let endsAt = session.endsAt {
            TimelineView(.periodic(from: endsAt.addingTimeInterval(-session.duration), by: 1)) { context in
                content(context.date)
            }
        } else {
            content(.now)
        }
    }
}

struct TimerRing: View {
    let fraction: Double
    let color: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.25), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

extension TimerKind {
    var color: Color {
        switch self {
        case .countdown: .orange
        case .focus: Color(red: 1, green: 0.42, blue: 0.4)
        case .shortBreak: .mint
        case .longBreak: .cyan
        }
    }
}
