import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var clipboard: ClipboardModel
    @ObservedObject var loginItem: LoginItem
    let updates: UpdateModel
    @AppStorage(LockScreenController.enabledKey) private var showsLockScreenMusic = true
    @AppStorage(LockScreenStyle.key) private var lockScreenStyle = LockScreenStyle.classic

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
            UpdateSettings(updates: updates)
            Section("Motyw wyspy") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 14) {
                    ForEach(IslandTheme.allCases) { theme in
                        ThemeButton(theme: theme, isSelected: settings.theme == theme) { settings.theme = theme }
                    }
                }
                .padding(.vertical, 6)
            }
            Section("Zakładki") {
                ForEach(settings.tabOrder, id: \.self) { tab in
                    TabRow(settings: settings, tab: tab)
                }
            }
            Section("Przy notchu") {
                Toggle("Okładka i korektor podczas muzyki", isOn: $settings.showsMusicActivity)
                Toggle("Ładowarka i niski poziom baterii", isOn: $settings.showsBatteryNotices)
                Toggle("Podłączenie słuchawek", isOn: $settings.showsHeadphones)
                Toggle("Koniec minutnika i Pomodoro", isOn: $settings.showsTimerNotices)
                Toggle("Przypomnienia o spotkaniach", isOn: $settings.showsMeetingReminders)
                Toggle("Chowaj wyspę na pełnym ekranie", isOn: $settings.hidesInFullScreen)
            }
            Section {
                Toggle("Historia schowka", isOn: Binding { clipboard.isEnabled } set: { $0 ? clipboard.enable() : clipboard.disable() })
            } footer: {
                Text("Pomija hasła z menedżerów haseł. Historia znika po zamknięciu Opala.")
            }
            Section("Ekran blokady") {
                Toggle("Muzyka na ekranie blokady", isOn: $showsLockScreenMusic)
                Picker("Styl", selection: $lockScreenStyle) {
                    ForEach(LockScreenStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .disabled(!showsLockScreenMusic)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 640)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}

private struct ThemeButton: View {
    let theme: IslandTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Color.black
                    .overlay { ThemeBackdrop(theme: theme) }
                    .frame(height: 54)
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 14, bottomTrailingRadius: 14, style: .continuous))
                    .padding(3)
                    .overlay {
                        UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 17, bottomTrailingRadius: 17, topTrailingRadius: 3, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 2)
                            .opacity(isSelected ? 1 : 0)
                    }
                Text(theme.title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
