import SwiftUI

struct LyricsView: View {
    let lyrics: Lyrics
    let track: Track
    var fontSize: CGFloat = 30
    let onSeek: (TimeInterval) -> Void

    private static let lead: TimeInterval = 0.25

    private var changes: [Date] {
        guard track.isPlaying else { return [track.updatedAt] }
        let start = track.updatedAt.addingTimeInterval(-track.position - Self.lead)
        return [track.updatedAt] + lyrics.lines.map { start.addingTimeInterval($0.time) }.filter { $0 > track.updatedAt }
    }

    var body: some View {
        TimelineView(.explicit(changes)) { context in
            let date = max(context.date, track.updatedAt)
            LyricsScroll(lines: lyrics.lines,
                         current: lyrics.index(at: track.position(at: date) + Self.lead + 0.01),
                         fontSize: fontSize,
                         onSeek: onSeek)
        }
    }
}

private struct LyricsScroll: View {
    let lines: [LyricLine]
    let current: Int?
    let fontSize: CGFloat
    let onSeek: (TimeInterval) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: fontSize * 0.55) {
                        ForEach(lines) { line in
                            row(line)
                                .id(line.id)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, geometry.size.height * 0.4)
                    .padding(.bottom, geometry.size.height * 0.6)
                }
                .scrollIndicators(.never)
                .onAppear { proxy.scrollTo(current ?? 0, anchor: anchor) }
                .onChange(of: current) {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.9)) {
                        proxy.scrollTo(current ?? 0, anchor: anchor)
                    }
                }
            }
        }
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0),
                                   .init(color: .black, location: 0.22),
                                   .init(color: .black, location: 0.7),
                                   .init(color: .clear, location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
    }

    private var anchor: UnitPoint {
        UnitPoint(x: 0, y: 0.4)
    }

    private func row(_ line: LyricLine) -> some View {
        let isCurrent = line.id == current
        let distance = abs(line.id - (current ?? 0))
        return Button { onSeek(line.time) } label: {
            Text(line.text.isEmpty ? "♪" : line.text)
                .font(.system(size: fontSize, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(isCurrent ? 1 : 0.38)
                .blur(radius: isCurrent || reduceMotion ? 0 : min(CGFloat(distance) * 0.6, 2.4))
                .scaleEffect(isCurrent || reduceMotion ? 1 : 0.96, anchor: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: current)
        }
        .buttonStyle(.press)
    }
}
