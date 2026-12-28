import SwiftUI

struct LockScreenClockView: View {
    let height: CGFloat

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(spacing: -height * 0.012) {
                Text(context.date.polishDay)
                    .font(.system(size: height * 0.024, weight: .semibold))
                    .opacity(0.85)
                Text(context.date.formatted(.dateTime.hour().minute().locale(.polish)))
                    .font(.system(size: height * 0.105, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.2), radius: 12)
        }
        .padding(.top, height * 0.055)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }
}

struct LockScreenPlayerView: View {
    @ObservedObject var music: MusicModel
    @ObservedObject var lyrics: LyricsModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    var body: some View {
        GeometryReader { geometry in
            if let track = music.track {
                HStack(spacing: geometry.size.width * 0.07) {
                    PlayerColumn(music: music, track: track, artworkSide: geometry.size.height * 0.54)
                        .frame(width: max(geometry.size.height * 0.62, 280))
                        .padding(.top, 36)
                    if let lyrics = lyrics.lyrics {
                        LyricsView(lyrics: lyrics, track: track, fontSize: geometry.size.height * 0.062) {
                            music.send(.seek($0))
                        }
                        .id(track.id)
                        .transition(.opacity.combined(with: .offset(x: 40)))
                    }
                }
                .padding(.horizontal, 50)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.85), value: lyrics.lyrics)
            }
        }
        .scaleEffect(isVisible || reduceMotion ? 1 : 0.88)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.8)) { isVisible = true }
        }
        .environment(\.colorScheme, .dark)
    }
}

private struct PlayerColumn: View {
    @ObservedObject var music: MusicModel
    let track: Track
    let artworkSide: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ArtworkView(image: music.cover?.image, cornerRadius: artworkSide * 0.07, symbolSize: artworkSide * 0.3)
                .frame(width: artworkSide, height: artworkSide)
                .scaleEffect(track.isPlaying ? 1 : 0.88)
                .shadow(color: .black.opacity(track.isPlaying ? 0.45 : 0.25), radius: track.isPlaying ? 20 : 12, y: 10)
                .animation(.spring(response: 0.5, dampingFraction: 0.7), value: track.isPlaying)
            Spacer(minLength: 12)
            VStack(spacing: 3) {
                Text(track.title)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
                Text(track.artist)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            ProgressRow(track: track, tint: .white) { music.send(.seek($0)) }
            Spacer(minLength: 8)
            HStack(spacing: 46) {
                ControlButton(symbol: "backward.fill", label: "Poprzedni utwór", size: 25, frame: 48) { music.send(.previous) }
                ControlButton(symbol: track.isPlaying ? "pause.fill" : "play.fill",
                              label: track.isPlaying ? "Wstrzymaj" : "Odtwórz",
                              size: 37,
                              frame: 56) { music.send(.playPause) }
                ControlButton(symbol: "forward.fill", label: "Następny utwór", size: 25, frame: 48) { music.send(.next) }
            }
        }
    }
}
