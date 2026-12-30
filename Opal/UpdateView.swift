import SwiftUI

struct UpdateBannerView: View {
    @ObservedObject var updates: UpdateModel
    let notchHeight: CGFloat
    let onDismiss: () -> Void

    private var title: String {
        switch updates.phase {
        case .checking: "Sprawdzam aktualizacje"
        case .idle, .current: "Masz najnowszą wersję"
        case .available, .downloading, .installing: "Nowa wersja Opala"
        case .failed: "Aktualizacja nieudana"
        }
    }

    private var detail: String {
        switch updates.phase {
        case .checking: "Chwila…"
        case .idle, .current: "Opal \(updates.version)"
        case .available: updates.release.map { "\(updates.version) → \($0.version)" } ?? ""
        case .downloading: "Pobieram…"
        case .installing: "Instaluję, zaraz wrócę"
        case .failed(let message): message
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 46, height: 46)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.6))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            action
            if !updates.isBusy {
                ControlButton(symbol: "xmark", label: "Zamknij", size: 11, frame: 26, action: onDismiss)
            }
        }
        .padding(.leading, 28)
        .padding(.trailing, 24)
        .frame(height: IslandMetrics.bannerHeight)
        .padding(.top, notchHeight)
        .frame(width: IslandMetrics.bannerWidth)
        .animation(.easeInOut(duration: 0.2), value: updates.phase)
    }

    @ViewBuilder private var action: some View {
        if updates.isBusy {
            ProgressView()
                .controlSize(.small)
                .padding(.trailing, 8)
        } else if case .failed = updates.phase {
            if updates.release != nil {
                BannerButton(title: "Pobierz sam") { updates.showPage() }
            }
        } else if updates.phase == .available {
            BannerButton(title: updates.canInstall ? "Aktualizuj" : "Pobierz") { Task { await updates.update() } }
        }
    }
}

private struct BannerButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(height: 32)
                .background(.blue, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.press)
        .fixedSize()
    }
}

struct UpdateMenu: View {
    @ObservedObject var updates: UpdateModel

    var body: some View {
        if let release = updates.release {
            Button("Zaktualizuj do wersji \(release.version.description)") { Task { await updates.update() } }
                .disabled(updates.isBusy)
        } else {
            Button("Sprawdź aktualizacje") { Task { await updates.check() } }
                .disabled(updates.isBusy)
        }
    }
}

struct UpdateSettings: View {
    @ObservedObject var updates: UpdateModel

    private var status: String {
        switch updates.phase {
        case .idle: "Opal \(updates.version)"
        case .checking: "Sprawdzam…"
        case .current: "Opal \(updates.version) to najnowsza wersja"
        case .available: "Dostępny Opal \(updates.release?.version.description ?? "")"
        case .downloading: "Pobieram…"
        case .installing: "Instaluję…"
        case .failed(let message): message
        }
    }

    var body: some View {
        Section("Aktualizacje") {
            Toggle("Sprawdzaj automatycznie", isOn: $updates.isAutomatic)
            LabeledContent(status) {
                if updates.release != nil {
                    Button(updates.canInstall ? "Aktualizuj" : "Pobierz") { Task { await updates.update() } }
                        .disabled(updates.isBusy)
                } else {
                    Button("Sprawdź teraz") { Task { await updates.check() } }
                        .disabled(updates.isBusy)
                }
            }
        }
    }
}
