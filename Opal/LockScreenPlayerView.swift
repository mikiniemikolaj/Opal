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
    let style: LockScreenStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    var body: some View {
        GeometryReader { geometry in
            if let track = music.track {
                content(track: track, size: geometry.size)
                    .padding(.horizontal, 50)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.85), value: lyrics.hasColumn)
                    .animation(.easeInOut(duration: 0.6), value: lyrics.lyrics)
                    .animation(.easeInOut(duration: 0.6), value: track.id)
            }
        }
        .scaleEffect(isVisible || reduceMotion ? 1 : 0.88)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.8)) { isVisible = true }
        }
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder private func content(track: Track, size: CGSize) -> some View {
        if style == .minimal {
            MinimalPlayer(music: music, track: track, height: size.height)
        } else if style == .lyrics, lyrics.hasColumn {
            VStack(spacing: size.height * 0.03) {
                lyricsColumn(track: track, fontSize: size.height * 0.1)
                CompactPlayer(music: music, track: track)
            }
            .padding(.top, 36)
        } else {
            HStack(spacing: size.width * 0.07) {
                PlayerColumn(music: music, track: track, showsVinyl: style == .vinyl, artworkSide: size.height * 0.54)
                    .frame(width: max(size.height * 0.62, 280))
                    .padding(.top, 36)
                if lyrics.hasColumn {
                    lyricsColumn(track: track, fontSize: size.height * 0.062)
                        .transition(.opacity.combined(with: .offset(x: 40)))
                }
            }
        }
    }

    private func lyricsColumn(track: Track, fontSize: CGFloat) -> some View {
        ZStack {
            Color.clear
            if let lyrics = lyrics.lyrics {
                LyricsView(lyrics: lyrics, track: track, fontSize: fontSize) { music.send(.seek($0)) }
                    .id(track.id)
                    .transition(.opacity)
            }
        }
    }
}

private struct PlayerColumn: View {
    @ObservedObject var music: MusicModel
    let track: Track
    let showsVinyl: Bool
    let artworkSide: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            if showsVinyl {
                VinylView(image: music.cover?.image, isPlaying: track.isPlaying, side: artworkSide)
            } else {
                FadingArtwork(image: music.cover?.image, side: artworkSide)
                    .scaleEffect(track.isPlaying ? 1 : 0.88)
                    .shadow(color: .black.opacity(track.isPlaying ? 0.45 : 0.25), radius: track.isPlaying ? 20 : 12, y: 10)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: track.isPlaying)
            }
            Spacer(minLength: 12)
            TrackTitle(track: track, titleSize: 21, artistSize: 16)
            Spacer(minLength: 8)
            ProgressRow(track: track, tint: .white) { music.send(.seek($0)) }
            Spacer(minLength: 8)
            PlayerControls(music: music, track: track)
        }
    }
}

private struct MinimalPlayer: View {
    @ObservedObject var music: MusicModel
    let track: Track
    let height: CGFloat

    var body: some View {
        VStack(spacing: height * 0.06) {
            Spacer(minLength: 0)
            TrackTitle(track: track, titleSize: height * 0.085, artistSize: height * 0.045)
            ProgressRow(track: track, tint: .white) { music.send(.seek($0)) }
                .frame(width: 320)
            PlayerControls(music: music, track: track)
        }
        .frame(maxWidth: 760)
    }
}

private struct CompactPlayer: View {
    @ObservedObject var music: MusicModel
    let track: Track

    var body: some View {
        HStack(spacing: 14) {
            FadingArtwork(image: music.cover?.image, side: 54)
            TrackTitle(track: track, titleSize: 17, artistSize: 14, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            PlayerControls(music: music, track: track, scale: 0.75)
        }
    }
}

private struct TrackTitle: View {
    let track: Track
    let titleSize: CGFloat
    let artistSize: CGFloat
    var alignment = HorizontalAlignment.center

    var body: some View {
        ZStack(alignment: Alignment(horizontal: alignment, vertical: .center)) {
            VStack(alignment: alignment, spacing: 3) {
                Text(track.title)
                    .font(.system(size: titleSize, weight: .bold))
                    .foregroundStyle(.white)
                Text(track.artist)
                    .font(.system(size: artistSize, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .lineLimit(1)
            .id(track.id)
            .transition(.blurReplace)
        }
    }
}

private struct PlayerControls: View {
    @ObservedObject var music: MusicModel
    let track: Track
    var scale: CGFloat = 1

    var body: some View {
        HStack(spacing: 46 * scale) {
            ControlButton(symbol: "backward.fill", label: "Poprzedni utwór", size: 25 * scale, frame: 48 * scale) { music.send(.previous) }
            ControlButton(symbol: track.isPlaying ? "pause.fill" : "play.fill",
                          label: track.isPlaying ? "Wstrzymaj" : "Odtwórz",
                          size: 37 * scale,
                          frame: 56 * scale) { music.send(.playPause) }
            ControlButton(symbol: "forward.fill", label: "Następny utwór", size: 25 * scale, frame: 48 * scale) { music.send(.next) }
        }
    }
}

private struct FadingArtwork: View {
    let image: NSImage?
    let side: CGFloat

    var body: some View {
        ZStack {
            ArtworkView(image: image, cornerRadius: side * (side < 100 ? 0.18 : 0.07), symbolSize: side * 0.3)
                .id(image.map(ObjectIdentifier.init))
                .transition(.opacity)
        }
        .frame(width: side, height: side)
        .animation(.easeInOut(duration: 1), value: image.map(ObjectIdentifier.init))
    }
}
