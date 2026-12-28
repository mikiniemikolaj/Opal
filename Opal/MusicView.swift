import SwiftUI

struct MusicView: View {
    @ObservedObject var music: MusicModel
    @ObservedObject var lyrics: LyricsModel
    @ObservedObject var settings: AppSettings
    let track: Track

    private var accent: Color {
        music.cover?.accent ?? .white
    }

    var body: some View {
        HStack(spacing: 18) {
            ArtworkView(image: music.cover?.image)
                .frame(width: 116, height: 116)
                .shadow(color: accent.opacity(0.35), radius: 14)
            VStack(alignment: .leading, spacing: 0) {
                if settings.showsIslandLyrics {
                    IslandLyrics(music: music, lyrics: lyrics, track: track)
                        .transition(.blurReplace)
                } else {
                    details
                        .transition(.blurReplace)
                }
                controls
            }
        }
        .frame(height: 120)
        .onChange(of: track.id, initial: true) { loadLyrics() }
        .onChange(of: settings.showsIslandLyrics) { loadLyrics() }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(track.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Text(track.artist)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.75))
            Spacer(minLength: 6)
            ProgressRow(track: track, tint: accent) { music.send(.seek($0)) }
        }
        .lineLimit(1)
    }

    private var controls: some View {
        HStack(spacing: 22) {
            ControlButton(symbol: "backward.fill", label: "Poprzedni utwór", size: 15) {
                music.send(.previous)
            }
            ControlButton(symbol: track.isPlaying ? "pause.fill" : "play.fill",
                          label: track.isPlaying ? "Wstrzymaj" : "Odtwórz",
                          size: 21) {
                music.send(.playPause)
            }
            ControlButton(symbol: "forward.fill", label: "Następny utwór", size: 15) {
                music.send(.next)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .trailing) {
            ControlButton(symbol: settings.showsIslandLyrics ? "quote.bubble.fill" : "quote.bubble",
                          label: settings.showsIslandLyrics ? "Ukryj tekst piosenki" : "Pokaż tekst piosenki",
                          size: 14) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { settings.showsIslandLyrics.toggle() }
            }
            .opacity(settings.showsIslandLyrics ? 1 : 0.7)
        }
        .padding(.top, 4)
    }

    private func loadLyrics() {
        if settings.showsIslandLyrics { lyrics.load(for: track) }
    }
}

private struct IslandLyrics: View {
    @ObservedObject var music: MusicModel
    @ObservedObject var lyrics: LyricsModel
    let track: Track

    var body: some View {
        ZStack {
            if let text = lyrics.lyrics {
                LyricsView(lyrics: text, track: track, fontSize: 15) { music.send(.seek($0)) }
                    .id(track.id)
                    .transition(.opacity)
            } else {
                VStack(spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(lyrics.isLoading ? "Szukam tekstu…" : "Nie znalazłem tekstu tej piosenki")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .lineLimit(1)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.3), value: lyrics.lyrics)
    }
}

struct ArtworkView: View {
    let image: NSImage?
    var cornerRadius: CGFloat = 14
    var symbolSize: CGFloat = 30

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.white.opacity(0.1))
            .overlay {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: symbolSize))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct ControlButton: View {
    let symbol: String
    let label: String
    let size: CGFloat
    var frame: CGFloat = 34
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: frame, height: frame)
                .background(.white.opacity(isHovered ? 0.15 : 0), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
    }
}

struct ProgressRow: View {
    let track: Track
    let tint: Color
    let onSeek: (TimeInterval) -> Void
    @State private var dragFraction: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: track.isPlaying ? 1 : 60)) { context in
            let position = dragFraction.map { $0 * track.duration } ?? track.position(at: max(context.date, track.updatedAt))
            HStack(spacing: 8) {
                Text(Self.text(position))
                bar(fraction: track.duration > 0 ? position / track.duration : 0)
                Text(Self.text(track.duration))
            }
            .font(.system(size: 11, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(.white.opacity(0.75))
        }
    }

    private func bar(fraction: Double) -> some View {
        DragBar(fraction: fraction, tint: tint) {
            dragFraction = $0
        } onEnd: {
            onSeek($0 * track.duration)
            dragFraction = nil
        }
        .disabled(track.duration <= 0)
    }

    private static func text(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let base = String(format: "%d:%02d", total / 60 % 60, total % 60)
        return total >= 3600 ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60) : base
    }
}

struct AccessView: View {
    let player: MusicPlayer

    var body: some View {
        VStack(spacing: 10) {
            Text("Opal nie ma dostępu do aplikacji \(player.name)")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
            Button("Otwórz ustawienia automatyzacji") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }
}
