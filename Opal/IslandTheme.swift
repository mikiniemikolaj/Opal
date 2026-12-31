import SwiftUI

enum IslandTheme: String, CaseIterable, Identifiable {
    case black
    case graphite
    case aurora
    case ocean
    case sunset
    case candy
    case cover
    case custom

    var id: Self { self }

    var title: String {
        switch self {
        case .black: "Czerń"
        case .graphite: "Grafit"
        case .aurora: "Zorza"
        case .ocean: "Ocean"
        case .sunset: "Zachód słońca"
        case .candy: "Cukierek"
        case .cover: "Okładka"
        case .custom: "Własny"
        }
    }

    var colors: [Color] {
        switch self {
        case .black: []
        case .graphite: [Color(white: 0.24), Color(white: 0.3), Color(white: 0.2)]
        case .aurora: [Color(red: 0.05, green: 0.55, blue: 0.45), Color(red: 0.12, green: 0.42, blue: 0.62), Color(red: 0.42, green: 0.2, blue: 0.68)]
        case .ocean: [Color(red: 0.02, green: 0.36, blue: 0.62), Color(red: 0.03, green: 0.5, blue: 0.66), Color(red: 0.08, green: 0.24, blue: 0.62)]
        case .sunset: [Color(red: 0.8, green: 0.36, blue: 0.12), Color(red: 0.74, green: 0.18, blue: 0.3), Color(red: 0.42, green: 0.14, blue: 0.5)]
        case .candy: [Color(red: 0.78, green: 0.24, blue: 0.55), Color(red: 0.52, green: 0.28, blue: 0.78), Color(red: 0.2, green: 0.42, blue: 0.82)]
        case .cover: IslandTheme.graphite.colors
        case .custom: ThemeColor.defaults.map(\.backdrop)
        }
    }
}

struct ThemeBackdrop: View {
    let colors: [Color]

    var body: some View {
        LinearGradient(colors: colors.isEmpty ? [.clear] : colors, startPoint: .leading, endPoint: .trailing)
            .opacity(0.72)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0.12), .init(color: .black, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
