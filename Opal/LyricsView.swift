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
                    LazyVStack(alignment: .leading, spacing: fontSize * 0.55) {
                        ForEach(lines) { line in
                            LyricRow(line: line,
                                     distance: distance(of: line),
                                     fontSize: fontSize,
                                     reduceMotion: reduceMotion,
                                     onSeek: onSeek)
                                .equatable()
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
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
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

    private func distance(of line: LyricLine) -> Int {
        guard let current else { return min(line.id + 1, 2) }
        return min(abs(line.id - current), 2)
    }

    private var anchor: UnitPoint {
        UnitPoint(x: 0, y: 0.4)
    }
}

private struct LyricRow: View, Equatable {
    let line: LyricLine
    let distance: Int
    let fontSize: CGFloat
    let reduceMotion: Bool
    let onSeek: (TimeInterval) -> Void

    nonisolated static func == (first: LyricRow, second: LyricRow) -> Bool {
        first.line == second.line
            && first.distance == second.distance
            && first.fontSize == second.fontSize
            && first.reduceMotion == second.reduceMotion
    }

    var body: some View {
        Button { onSeek(line.time) } label: {
            Text(line.text.isEmpty ? "♪" : line.text)
                .font(.system(size: fontSize, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(distance == 0 ? 1 : 0.38)
                .blur(radius: reduceMotion ? 0 : [0, 0.8, 1.8][distance])
                .scaleEffect(distance == 0 || reduceMotion ? 1 : 0.96, anchor: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .animation(.easeInOut(duration: 0.35), value: distance)
        }
        .buttonStyle(.press)
    }
}
