import SwiftUI

enum WeatherCondition: Equatable {
    case clear, partlyCloudy, cloudy, fog, drizzle, rain, snow, storm

    init(code: Int) {
        switch code {
        case 0, 1: self = .clear
        case 2: self = .partlyCloudy
        case 45, 48: self = .fog
        case 51...57: self = .drizzle
        case 61...67, 80...82: self = .rain
        case 71...77, 85, 86: self = .snow
        case 95...99: self = .storm
        default: self = .cloudy
        }
    }

    func title(isDay: Bool) -> String {
        switch self {
        case .clear: isDay ? "Słonecznie" : "Bezchmurnie"
        case .partlyCloudy: "Częściowe zachmurzenie"
        case .cloudy: "Pochmurno"
        case .fog: "Mgła"
        case .drizzle: "Mżawka"
        case .rain: "Deszcz"
        case .snow: "Śnieg"
        case .storm: "Burza"
        }
    }

    func symbol(isDay: Bool) -> String {
        switch self {
        case .clear: isDay ? "sun.max.fill" : "moon.stars.fill"
        case .partlyCloudy: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case .cloudy: "cloud.fill"
        case .fog: "cloud.fog.fill"
        case .drizzle: "cloud.drizzle.fill"
        case .rain: "cloud.rain.fill"
        case .snow: "cloud.snow.fill"
        case .storm: "cloud.bolt.rain.fill"
        }
    }

    func sky(isDay: Bool) -> [Color] {
        switch (self, isDay) {
        case (.clear, true): [Color(red: 0.10, green: 0.42, blue: 0.86), Color(red: 0.36, green: 0.68, blue: 0.96)]
        case (.clear, false): [Color(red: 0.05, green: 0.06, blue: 0.20), Color(red: 0.19, green: 0.18, blue: 0.44)]
        case (.partlyCloudy, true): [Color(red: 0.18, green: 0.42, blue: 0.72), Color(red: 0.45, green: 0.62, blue: 0.80)]
        case (.partlyCloudy, false): [Color(red: 0.08, green: 0.10, blue: 0.22), Color(red: 0.24, green: 0.26, blue: 0.42)]
        case (.cloudy, true), (.fog, true): [Color(red: 0.30, green: 0.37, blue: 0.46), Color(red: 0.47, green: 0.54, blue: 0.62)]
        case (.cloudy, false), (.fog, false): [Color(red: 0.12, green: 0.14, blue: 0.20), Color(red: 0.26, green: 0.29, blue: 0.36)]
        case (.drizzle, true), (.rain, true): [Color(red: 0.16, green: 0.25, blue: 0.38), Color(red: 0.31, green: 0.44, blue: 0.57)]
        case (.drizzle, false), (.rain, false): [Color(red: 0.07, green: 0.11, blue: 0.19), Color(red: 0.18, green: 0.26, blue: 0.37)]
        case (.snow, true): [Color(red: 0.36, green: 0.49, blue: 0.66), Color(red: 0.55, green: 0.66, blue: 0.79)]
        case (.snow, false): [Color(red: 0.14, green: 0.18, blue: 0.30), Color(red: 0.32, green: 0.38, blue: 0.52)]
        case (.storm, _): [Color(red: 0.13, green: 0.11, blue: 0.24), Color(red: 0.32, green: 0.27, blue: 0.45)]
        }
    }
}
