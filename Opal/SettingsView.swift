import ServiceManagement
import SwiftUI

enum SettingsPage: String, CaseIterable, Identifiable {
    case appearance
    case tabs
    case notch
    case lockScreen
    case general
    case updates

    var id: Self { self }

    var title: String {
        switch self {
        case .appearance: "Motywy"
        case .tabs: "Zakładki"
        case .notch: "Przy notchu"
        case .lockScreen: "Ekran blokady"
        case .general: "Ogólne"
        case .updates: "Aktualizacje"
        }
    }

    var symbol: String {
        switch self {
        case .appearance: "paintpalette.fill"
        case .tabs: "square.grid.2x2.fill"
        case .notch: "bell.fill"
        case .lockScreen: "lock.fill"
        case .general: "gearshape.fill"
        case .updates: "arrow.triangle.2.circlepath"
        }
    }

    var color: Color {
        switch self {
        case .appearance: .pink
        case .tabs: .blue
        case .notch: .orange
        case .lockScreen: .indigo
        case .general: .gray
        case .updates: .green
        }
    }
}

struct SettingsView: View {
    static let size = CGSize(width: 720, height: 620)

    let settings: AppSettings
    let music: MusicModel
    let weather: WeatherModel
    let clipboard: ClipboardModel
    let loginItem: LoginItem
    let updates: UpdateModel
    @State var page = SettingsPage.appearance

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                Text(page.title)
                    .font(.system(size: 22, weight: .bold))
                    .padding(.horizontal, 24)
                    .padding(.top, 26)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .frame(width: 38, height: 38)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Opal")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Wersja \(updates.version.description)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 14)
            ForEach(SettingsPage.allCases) { item in
                PageButton(page: item, isSelected: page == item, updates: updates) { page = item }
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 48)
        .frame(width: 190)
        .background(.regularMaterial)
    }

    @ViewBuilder private var content: some View {
        switch page {
        case .appearance: AppearancePage(settings: settings, music: music)
        case .tabs: TabsPage(settings: settings)
        case .notch: NotchPage(settings: settings, weather: weather)
        case .lockScreen: LockScreenPage()
        case .general: GeneralPage(settings: settings, clipboard: clipboard, loginItem: loginItem)
        case .updates: UpdatesPage(updates: updates)
        }
    }
}

private struct PageButton: View {
    let page: SettingsPage
    let isSelected: Bool
    let updates: UpdateModel
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: page.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(page.color.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(page.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                Spacer(minLength: 0)
                if page == .updates { UpdateBadge(updates: updates) }
            }
            .padding(.horizontal, 8)
            .frame(height: 34)
            .background(.primary.opacity(isSelected ? 0.1 : 0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct TabsPage: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        Form {
            Section {
                ForEach(settings.tabOrder, id: \.self) { tab in
                    TabRow(settings: settings, tab: tab)
                }
            } footer: {
                Text("Kolejność i widoczność zakładek w rozwiniętej wyspie.")
            }
        }
        .formStyle(.grouped)
    }
}

private struct NotchPage: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var weather: WeatherModel

    var body: some View {
        Form {
            Section {
                Toggle("Okładka i korektor podczas muzyki", isOn: $settings.showsMusicActivity)
                Toggle("Ładowarka i niski poziom baterii", isOn: $settings.showsBatteryNotices)
                Toggle("Podłączenie słuchawek", isOn: $settings.showsHeadphones)
                Toggle("Koniec minutnika i Pomodoro", isOn: $settings.showsTimerNotices)
                Toggle("Przypomnienia o spotkaniach", isOn: $settings.showsMeetingReminders)
            }
            Section {
                Toggle("Ostrzeżenia o deszczu i burzach", isOn: $settings.showsWeatherAlerts)
            } footer: {
                Text("Do godziny przed opadami. Miasto: \(weather.place.name). Zmienisz je w zakładce Pogoda w wyspie.")
            }
            Section {
                Toggle("Chowaj wyspę na pełnym ekranie", isOn: $settings.hidesInFullScreen)
            }
        }
        .formStyle(.grouped)
    }
}

private struct LockScreenPage: View {
    @AppStorage(LockScreenController.enabledKey) private var showsLockScreenMusic = true
    @AppStorage(LockScreenStyle.key) private var lockScreenStyle = LockScreenStyle.classic

    var body: some View {
        Form {
            Toggle("Muzyka na ekranie blokady", isOn: $showsLockScreenMusic)
            Picker("Styl", selection: $lockScreenStyle) {
                ForEach(LockScreenStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .disabled(!showsLockScreenMusic)
        }
        .formStyle(.grouped)
    }
}

private struct GeneralPage: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var clipboard: ClipboardModel
    @ObservedObject var loginItem: LoginItem

    var body: some View {
        Form {
            Section {
                Toggle("Uruchamiaj przy logowaniu", isOn: Binding { loginItem.isOn } set: { loginItem.setOn($0) })
                    .disabled(!loginItem.isInstalled && !loginItem.isOn)
                if loginItem.status == .requiresApproval {
                    Button("Zezwól w Ustawieniach systemowych") { SMAppService.openSystemSettingsLoginItems() }
                }
            } footer: {
                if !loginItem.isInstalled {
                    Text("Działa po otwarciu Opala z folderu Aplikacje.")
                }
            }
            Section {
                Toggle("Historia schowka", isOn: Binding { clipboard.isEnabled } set: { $0 ? clipboard.enable() : clipboard.disable() })
            } footer: {
                Text("Pomija hasła z menedżerów haseł. Historia znika po zamknięciu Opala.")
            }
        }
        .formStyle(.grouped)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}

private struct TabRow: View {
    @ObservedObject var settings: AppSettings
    let tab: IslandTab

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: tab.symbol)
                .frame(width: 22)
                .foregroundStyle(.secondary)
            Text(tab.title)
            Spacer()
            moveButton("chevron.up", label: "Przenieś wyżej: \(tab.title)", offset: -1)
            moveButton("chevron.down", label: "Przenieś niżej: \(tab.title)", offset: 1)
            Toggle("Pokazuj: \(tab.title)", isOn: Binding { settings.isVisible(tab) } set: { settings.setVisible($0, for: tab) })
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(tab == .home)
        }
    }

    private func moveButton(_ symbol: String, label: String, offset: Int) -> some View {
        Button { withAnimation(.snappy) { settings.move(tab, by: offset) } } label: {
            Image(systemName: symbol)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(!settings.canMove(tab, by: offset))
        .accessibilityLabel(label)
    }
}
