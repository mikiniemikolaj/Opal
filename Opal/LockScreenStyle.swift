import Foundation

enum LockScreenStyle: String, CaseIterable, Identifiable {
    case classic
    case vinyl
    case lyrics
    case minimal

    static let key = "lockScreenStyle"

    static var current: LockScreenStyle {
        UserDefaults.standard.string(forKey: key).flatMap(LockScreenStyle.init) ?? .classic
    }

    var id: Self { self }

    var title: String {
        switch self {
        case .classic: "Klasyczny"
        case .vinyl: "Płyta winylowa"
        case .lyrics: "Sam tekst"
        case .minimal: "Minimalistyczny"
        }
    }

    var showsLyrics: Bool {
        self != .minimal
    }
}
