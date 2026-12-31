import SwiftUI

struct WeatherAlertView: View {
    let alert: WeatherAlert
    let notchHeight: CGFloat
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: alert.condition.symbol(isDay: true))
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(LinearGradient(colors: alert.condition.sky(isDay: true), startPoint: .top, endPoint: .bottom),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            TimelineView(.periodic(from: .now, by: 30)) { context in
                VStack(alignment: .leading, spacing: 1) {
                    Text(alert.kind == .storm ? "Zbliża się burza" : "Niedługo zacznie padać")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(alert.detail(at: context.date))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            ControlButton(symbol: "xmark", label: "Zamknij", size: 11, frame: 26, action: onDismiss)
        }
        .padding(.leading, 30)
        .padding(.trailing, 24)
        .frame(height: IslandMetrics.bannerHeight)
        .padding(.top, notchHeight)
        .frame(width: IslandMetrics.bannerWidth)
    }
}
