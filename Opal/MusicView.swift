import SwiftUI

struct MusicView: View {
    @ObservedObject var music: MusicModel
    let track: Track

    var body: some View {
        HStack(spacing: 18) {
            ArtworkView(image: music.artwork)
                .frame(width: 104, height: 104)
            VStack(alignment: .leading, spacing: 0) {
                Text(track.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text(track.artist)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer(minLength: 6)
                ProgressRow(track: track) { music.send(.seek($0)) }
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
                .padding(.top, 4)
            }
            .lineLimit(1)
        }
        .frame(height: 108)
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
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(.white.opacity(isHovered ? 0.15 : 0), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
    }
}

struct ProgressRow: View {
    let track: Track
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
            .foregroundStyle(.white.opacity(0.6))
        }
    }

    private func bar(fraction: Double) -> some View {
        GeometryReader { geometry in
            Capsule()
                .fill(.white.opacity(0.2))
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.white)
                        .frame(width: geometry.size.width * fraction)
                }
                .clipShape(Capsule())
                .frame(height: 5)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { dragFraction = Self.fraction($0.location.x, in: geometry.size.width) }
                        .onEnded {
                            onSeek(Self.fraction($0.location.x, in: geometry.size.width) * track.duration)
                            dragFraction = nil
                        },
                    including: track.duration > 0 ? .all : .none
                )
        }
        .frame(height: 16)
    }

    private static func fraction(_ x: CGFloat, in width: CGFloat) -> Double {
        width > 0 ? min(max(x / width, 0), 1) : 0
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
