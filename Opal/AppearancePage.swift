import SwiftUI

struct AppearancePage: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var music: MusicModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                IslandPreview(theme: settings.theme, music: music)
                CoverThemeButton(cover: music.track == nil ? nil : music.cover, isSelected: settings.theme == .cover) { settings.theme = .cover }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3), spacing: 14) {
                    ForEach(IslandTheme.allCases.filter { $0 != .cover }) { theme in
                        ThemeButton(theme: theme, isSelected: settings.theme == theme) { settings.theme = theme }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
    }
}

private struct IslandPreview: View {
    let theme: IslandTheme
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
                            ThemeBackdrop(theme: theme)
                                .opacity(theme == .cover && cover != nil ? 0 : 1)
                            CoverBackdrop(cover: cover, isVivid: true)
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

private struct CoverThemeButton: View {
    let cover: Cover?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Color.black
                .overlay {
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
                }
                .overlay {
                    HStack(spacing: 12) {
                        ArtworkView(image: cover?.icon, cornerRadius: 8, symbolSize: 16)
                            .frame(width: 42, height: 42)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(IslandTheme.cover.title)
                                .font(.system(size: 14, weight: .semibold))
                            Text("Kolory albumu, którego słuchasz, w całej wyspie")
                                .font(.system(size: 12))
                                .opacity(0.85)
                        }
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                }
                .frame(height: 66)
                .modifier(SelectionRing(isSelected: isSelected))
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
                    .overlay { ThemeBackdrop(theme: theme) }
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
