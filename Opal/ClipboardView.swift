import SwiftUI

struct ClipboardView: View {
    @ObservedObject var clipboard: ClipboardModel

    var body: some View {
        Group {
            if !clipboard.isEnabled {
                ClipboardPrompt(title: "Historia schowka",
                                text: "Opal zapamięta 30 ostatnich rzeczy, które skopiujesz. Pomija hasła z menedżerów haseł i niczego nie zapisuje na dysku.",
                                button: "Włącz") { clipboard.enable() }
            } else if !clipboard.isAllowed {
                ClipboardPrompt(title: "Potrzebna zgoda",
                                text: "W ustawieniach „Wklejanie z innych aplikacji” wybierz przy Opalu stałe zezwolenie.",
                                button: "Otwórz ustawienia") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Pasteboard") {
                        NSWorkspace.shared.open(url)
                    }
                }
            } else if clipboard.items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 24))
                    Text("Skopiuj coś, a pojawi się tutaj")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.45))
            } else {
                history
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 126)
        .onAppear { clipboard.refreshAccess() }
    }

    private var history: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Schowek")
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Button("Wyczyść") { withAnimation(.snappy) { clipboard.clear() } }
                    .buttonStyle(.press)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .font(.system(size: 11, weight: .semibold))
            .frame(height: 16)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                    ForEach(clipboard.items) { item in
                        ClipboardCard(item: item, isCopied: clipboard.copiedID == item.id) {
                            clipboard.copy(item)
                        } onRemove: {
                            withAnimation(.snappy) { clipboard.remove(item) }
                        }
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                }
            }
            .scrollIndicators(.never)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

private struct ClipboardCard: View {
    let item: ClipboardItem
    let isCopied: Bool
    let onCopy: () -> Void
    let onRemove: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onCopy) {
            HStack(spacing: 9) {
                icon
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(isCopied ? "Skopiowano" : item.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: isHovered ? 16 : 0)
            }
            .padding(.horizontal, 8)
            .frame(height: 48)
            .background(.white.opacity(isHovered ? 0.17 : 0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .overlay(alignment: .trailing) {
            if isHovered {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 24, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityLabel("Usuń ze schowka")
            }
        }
        .onHover { isHovered = $0 }
    }

    @ViewBuilder private var icon: some View {
        if !isCopied, let thumbnail = item.thumbnail {
            Image(nsImage: thumbnail)
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: isCopied ? "checkmark" : item.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 32, height: 32)
                .background(isCopied ? AnyShapeStyle(Color.joinAccent) : AnyShapeStyle(.white.opacity(0.14)))
        }
    }
}

private struct ClipboardPrompt: View {
    let title: String
    let text: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 400)
            Button(action: action) {
                Text(button)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .frame(height: 28)
                    .background(.white, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.press)
            .padding(.top, 2)
        }
    }
}
