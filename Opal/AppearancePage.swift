import SwiftUI

struct AppearancePage: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var music: MusicModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                IslandPreview(theme: settings.theme, colors: settings.colors(of: settings.theme), music: music)
                VStack(spacing: 12) {
                    HStack(spacing: 14) {
                        CoverThemeButton(cover: music.track == nil ? nil : music.cover, isSelected: settings.theme == .cover) { settings.theme = .cover }
                        CustomThemeButton(colors: settings.colors(of: .custom), isSelected: settings.theme == .custom) { settings.theme = .custom }
                    }
                    if settings.theme == .custom {
                        CustomColorRow(settings: settings)
                            .transition(.opacity)
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3), spacing: 14) {
                    ForEach(IslandTheme.allCases.filter { $0 != .cover && $0 != .custom }) { theme in
                        ThemeButton(theme: theme, isSelected: settings.theme == theme) { settings.theme = theme }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .animation(.easeInOut(duration: 0.2), value: settings.theme == .custom)
        }
    }
}

private struct IslandPreview: View {
    let theme: IslandTheme
    let colors: [Color]
    @ObservedObject var music: MusicModel

    private var cover: Cover? {
        music.track == nil ? nil : music.cover
    }

    var body: some View {
        LinearGradient(colors: [Color(red: 0.36, green: 0.47, blue: 0.72), Color(red: 0.62, green: 0.5, blue: 0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
            .frame(height: 158)
            .overlay(alignment: .top) {
                IslandShape(topRadius: 10, bottomRadius: 22)
                    .fill(.black)
                    .overlay {
                        ZStack {
                            ThemeBackdrop(colors: colors)
                                .opacity(theme == .cover && cover != nil ? 0 : 1)
                            CoverBackdrop(cover: cover)
                                .opacity(theme == .cover ? 1 : 0)
                        }
                        .animation(.easeInOut(duration: 0.3), value: theme)
                    }
                    .overlay(alignment: .bottom) { content }
                    .clipShape(IslandShape(topRadius: 10, bottomRadius: 22))
                    .overlay(alignment: .top) {
                        UnevenRoundedRectangle(bottomLeadingRadius: 8, bottomTrailingRadius: 8, style: .continuous)
                            .fill(.black)
                            .frame(width: 104, height: 20)
                    }
                    .frame(width: 330, height: 122)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Podgląd motywu \(theme.title)")
    }

    private var content: some View {
        HStack(spacing: 12) {
            ArtworkView(image: cover?.image, cornerRadius: 10, symbolSize: 20)
                .frame(width: 62, height: 62)
            VStack(alignment: .leading, spacing: 2) {
                Text(music.track?.title ?? "Tytuł utworu")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(music.track?.artist ?? "Wykonawca")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.75))
                Capsule()
                    .fill(.white.opacity(0.25))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(cover?.accent ?? .white)
                            .frame(width: 70)
                    }
                    .frame(height: 4)
                    .padding(.top, 8)
            }
            .lineLimit(1)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 18)
    }
}

private struct SelectionRing: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .padding(3)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
    }
}

private struct FeaturedThemeButton<Backdrop: View, Icon: View>: View {
    let title: String
    let detail: String
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let backdrop: Backdrop
    @ViewBuilder let icon: Icon

    var body: some View {
        Button(action: action) {
            Color.black
                .overlay { backdrop }
                .overlay {
                    HStack(spacing: 11) {
                        icon
                            .frame(width: 42, height: 42)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(title)
                                .font(.system(size: 14, weight: .semibold))
                            Text(detail)
                                .font(.system(size: 11))
                                .opacity(0.85)
                        }
                        .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                }
                .frame(height: 66)
                .modifier(SelectionRing(isSelected: isSelected))
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct CoverThemeButton: View {
    let cover: Cover?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        FeaturedThemeButton(title: IslandTheme.cover.title, detail: "Kolory grającego albumu", isSelected: isSelected, action: action) {
            if let cover {
                Image(nsImage: cover.backdrop)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .opacity(cover.vividOpacity)
            } else {
                LinearGradient(colors: [.pink, .orange, .teal, .indigo], startPoint: .leading, endPoint: .trailing)
                    .opacity(0.6)
            }
        } icon: {
            ArtworkView(image: cover?.icon, cornerRadius: 8, symbolSize: 16)
        }
    }
}

private struct CustomThemeButton: View {
    let colors: [Color]
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        FeaturedThemeButton(title: IslandTheme.custom.title, detail: "Kolory, które wybierzesz", isSelected: isSelected, action: action) {
            LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                .opacity(0.8)
        } icon: {
            Image(systemName: "paintbrush.pointed.fill")
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

private struct CustomColorRow: View {
    @ObservedObject var settings: AppSettings

    private static let labels = ["Z lewej", "Środek", "Z prawej"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Self.labels.indices, id: \.self) { index in
                ColorPicker(Self.labels[index], selection: color(at: index), supportsOpacity: false)
                    .frame(maxWidth: .infinity)
            }
        }
        .font(.system(size: 12))
        .padding(.vertical, 9)
        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 3)
    }

    private func color(at index: Int) -> Binding<Color> {
        Binding {
            settings.customColors[index].color
        } set: { color in
            if let color = ThemeColor(color), color != settings.customColors[index] { settings.customColors[index] = color }
        }
    }
}

private struct ThemeButton: View {
    let theme: IslandTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Color.black
                    .overlay { ThemeBackdrop(colors: theme.colors) }
                    .frame(height: 58)
                    .modifier(SelectionRing(isSelected: isSelected))
                Text(theme.title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
