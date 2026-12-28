import SwiftUI

struct BatteryNoticeView: View {
    let notice: BatteryNotice
    let height: CGFloat

    private var title: String {
        switch notice.kind {
        case .pluggedIn: "Ładowarka"
        case .unplugged: "Bateria"
        case .low: "Niski poziom"
        }
    }

    private var color: Color {
        switch notice.kind {
        case .pluggedIn: .green
        case .unplugged: .white
        case .low: .red
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(title)
                .foregroundStyle(.white)
                .frame(width: IslandMetrics.noticeWidth)
            Spacer(minLength: 0)
            BatteryLabel(state: BatteryState(percent: notice.percent, isPluggedIn: notice.kind == .pluggedIn))
                .foregroundStyle(color)
                .frame(width: IslandMetrics.noticeWidth)
        }
        .font(.system(size: 12, weight: .semibold))
        .lineLimit(1)
        .padding(.horizontal, IslandShape.collapsedTopRadius)
        .frame(height: height)
    }
}

struct BatteryLabel: View {
    let state: BatteryState

    private var symbol: String {
        if state.isPluggedIn { return "battery.100percent.bolt" }
        switch state.percent {
        case 88...: return "battery.100percent"
        case 63..<88: return "battery.75percent"
        case 38..<63: return "battery.50percent"
        case 11..<38: return "battery.25percent"
        default: return "battery.0percent"
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            Text("\(state.percent)%")
                .monospacedDigit()
            Image(systemName: symbol)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.isPluggedIn ? "Bateria \(state.percent)%, podłączona ładowarka" : "Bateria \(state.percent)%")
    }
}
