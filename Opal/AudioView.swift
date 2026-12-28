import SwiftUI

struct AudioView: View {
    @ObservedObject var audio: AudioModel
    @ObservedObject var headphones: HeadphonesModel

    var body: some View {
        VStack(spacing: 10) {
            VolumeRow(audio: audio)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                    ForEach(audio.devices) { device in
                        DeviceButton(device: device, connected: headphones.connected.first { $0.uid == device.uid }, isSelected: device.id == audio.currentID) {
                            audio.select(device)
                        }
                    }
                }
            }
            .scrollIndicators(.never)
        }
        .frame(height: 120)
    }
}

private struct VolumeRow: View {
    @ObservedObject var audio: AudioModel
    @State private var dragValue: Double?

    private var level: Double {
        dragValue ?? (audio.isMuted ? 0 : audio.volume ?? 0)
    }

    private var symbol: String {
        if level == 0 { return "speaker.slash.fill" }
        return level < 0.5 ? "speaker.wave.1.fill" : "speaker.wave.3.fill"
    }

    var body: some View {
        HStack(spacing: 8) {
            ControlButton(symbol: symbol, label: audio.isMuted ? "Włącz dźwięk" : "Wycisz", size: 14) {
                audio.toggleMute()
            }
            if audio.volume != nil {
                DragBar(fraction: level, height: 8) {
                    dragValue = $0
                    audio.setVolume($0)
                } onEnd: {
                    audio.setVolume($0)
                    dragValue = nil
                }
                .accessibilityElement()
                .accessibilityLabel("Głośność")
                .accessibilityValue("\(Int((level * 100).rounded()))%")
                .accessibilityAdjustableAction { direction in
                    audio.setVolume(level + (direction == .increment ? 0.1 : -0.1))
                }
                Text("\(Int((level * 100).rounded()))%")
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 38, alignment: .trailing)
            } else {
                Text("Tego wyjścia nie da się regulować z Maca")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
            }
        }
    }
}

private struct DeviceButton: View {
    let device: AudioDevice
    let connected: Headphones?
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: connected?.symbol ?? device.symbol)
                    .frame(width: 18)
                Text(device.name)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let percent = connected?.info.lowest {
                    Text("\(percent)%")
                        .monospacedDigit()
                        .opacity(0.6)
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isSelected ? .black : .white)
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(.white.opacity(isSelected ? 1 : isHovered ? 0.2 : 0.1),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
