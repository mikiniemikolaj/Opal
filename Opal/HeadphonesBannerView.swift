import SwiftUI

struct HeadphonesBannerView: View {
    let device: Headphones
    @ObservedObject var headphones: HeadphonesModel
    let notchHeight: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasArrived = false

    private var current: Headphones {
        headphones.connected.first { $0.uid == device.uid } ?? device
    }

    private var levels: [(id: String, symbol: String?, label: String, percent: Int)] {
        let info = current.info
        let parts: [(String, String?, String, Int?)] = [
            ("main", nil, "Bateria", info.main),
            ("left", "l.circle.fill", "Lewa słuchawka", info.left),
            ("right", "r.circle.fill", "Prawa słuchawka", info.right),
            ("case", "airpods.chargingcase.fill", "Etui", info.chargingCase)
        ]
        return parts.compactMap { part in part.3.map { (part.0, part.1, part.2, $0) } }
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: current.symbol)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .scaleEffect(hasArrived || reduceMotion ? 1 : 0.3)
                .rotationEffect(.degrees(hasArrived || reduceMotion ? 0 : -35))
                .opacity(hasArrived ? 1 : 0)
            VStack(alignment: .leading, spacing: 1) {
                Text(current.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Połączono")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                ForEach(levels, id: \.id) { level in
                    LevelRing(percent: level.percent, symbol: level.symbol, label: level.label)
                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: current.info)
        }
        .padding(.leading, 28)
        .padding(.trailing, 30)
        .frame(height: IslandMetrics.bannerHeight)
        .padding(.top, notchHeight)
        .frame(width: IslandMetrics.bannerWidth)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.15)) { hasArrived = true }
        }
    }
}

private struct LevelRing: View {
    let percent: Int
    let symbol: String?
    let label: String

    private var color: Color {
        percent > 20 ? .green : .red
    }

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                TimerRing(fraction: Double(percent) / 100, color: color, lineWidth: 3.5)
                Text("\(percent)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(width: 32, height: 32)
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(height: 10)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) \(percent)%")
    }
}
