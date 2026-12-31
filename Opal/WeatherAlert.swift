import Foundation

struct QuarterForecast: Equatable {
    static let length: TimeInterval = 15 * 60

    let end: Date
    let precipitation: Double
    let condition: WeatherCondition

    var start: Date { end - Self.length }

    var isStormy: Bool { condition == .storm }

    var isRainy: Bool {
        guard precipitation >= 0.1 else { return false }
        return condition != .snow
    }
}

struct WeatherAlert: Equatable {
    enum Kind: Equatable {
        case rain
        case storm
    }

    static let horizon: TimeInterval = 60 * 60

    let kind: Kind
    let start: Date
    let place: String

    var condition: WeatherCondition {
        kind == .storm ? .storm : .rain
    }

    func detail(at date: Date) -> String {
        let minutes = Int((start.timeIntervalSince(date) / 300).rounded()) * 5
        return "\(minutes < 5 ? "Lada chwila" : "Za około \(minutes) min") · \(place)"
    }

    static func next(in quarters: [QuarterForecast], at date: Date, place: String) -> WeatherAlert? {
        next(.storm, in: quarters, at: date, place: place, where: \.isStormy)
            ?? next(.rain, in: quarters, at: date, place: place) { $0.isRainy || $0.isStormy }
    }

    private static func next(_ kind: Kind, in quarters: [QuarterForecast], at date: Date, place: String, where matches: (QuarterForecast) -> Bool) -> WeatherAlert? {
        let upcoming = quarters.filter { $0.end > date }.sorted { $0.end < $1.end }
        guard let first = upcoming.first(where: matches),
              first.start > date, first.start <= date + horizon else { return nil }
        return WeatherAlert(kind: kind, start: first.start, place: place)
    }
}
