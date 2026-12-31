import SwiftUI

struct UpdatesPage: View {
    @ObservedObject var updates: UpdateModel

    private var title: String {
        switch updates.phase {
        case .checking: "Sprawdzam aktualizacje…"
        case .current: "Opal jest aktualny"
        case .idle: "Opal \(updates.version)"
        case .available, .downloading, .installing: "Opal \(updates.release?.version.description ?? "")"
        case .failed: "Coś poszło nie tak"
        }
    }

    private var detail: String {
        switch updates.phase {
        case .checking, .idle, .current: "Masz wersję \(updates.version)"
        case .available: "Dostępna aktualizacja. Masz wersję \(updates.version)"
        case .downloading: "Pobieram…"
        case .installing: "Instaluję, Opal zaraz uruchomi się ponownie"
        case .failed(let message): message
        }
    }

    private var checkText: String {
        guard let date = updates.checkDate else { return "Jeszcze nie sprawdzano" }
        let time = date.formatted(.dateTime.hour().minute().locale(.polish))
        if Calendar.current.isDateInToday(date) { return "Dzisiaj, \(time)" }
        if Calendar.current.isDateInYesterday(date) { return "Wczoraj, \(time)" }
        return "\(date.formatted(.dateTime.day().month(.wide).locale(.polish))), \(time)"
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable()
                        .frame(width: 56, height: 56)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                        Text(detail)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    action
                }
                .padding(.vertical, 4)
                if let release = updates.release {
                    if !release.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Co nowego")
                                .font(.system(size: 13, weight: .semibold))
                            Text(Self.text(release.notes))
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, 4)
                    }
                    Button("Więcej informacji na GitHubie") { updates.showPage() }
                        .buttonStyle(.link)
                }
            }
            Section {
                Toggle("Sprawdzaj automatycznie", isOn: $updates.isAutomatic)
                LabeledContent("Ostatnie sprawdzenie", value: checkText)
            } footer: {
                Text("Opal sprawdza GitHuba co kilka godzin i pokazuje nową wersję w wyspie. Instaluje ją dopiero po kliknięciu.")
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder private var action: some View {
        if updates.isBusy {
            ProgressView()
                .controlSize(.small)
        } else if updates.release != nil {
            Button(updates.canInstall ? "Aktualizuj" : "Pobierz") { Task { await updates.update() } }
                .buttonStyle(.borderedProminent)
        } else {
            Button("Sprawdź teraz") { Task { await updates.check() } }
        }
    }

    static func text(_ notes: String) -> AttributedString {
        let lines = notes.replacingOccurrences(of: "\r\n", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.hasPrefix("- ") ? "• " + $0.dropFirst(2) : String($0) }
            .joined(separator: "\n")
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: lines, options: options)) ?? AttributedString(lines)
    }
}

struct UpdateBadge: View {
    @ObservedObject var updates: UpdateModel

    var body: some View {
        if updates.release != nil {
            Text("1")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 18, height: 18)
                .background(.red, in: Circle())
                .accessibilityLabel("Dostępna aktualizacja")
        }
    }
}
