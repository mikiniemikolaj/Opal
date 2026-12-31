import Combine
import Foundation

@MainActor
final class WeatherAlertModel {
    private static let interval: Duration = .seconds(15 * 60)
    private static let retryInterval: Duration = .seconds(3 * 60)
    private static let pause: TimeInterval = 3 * 3600

    let alerts = PassthroughSubject<WeatherAlert, Never>()

    private let service: WeatherService
    private var lastAlerts: [WeatherAlert.Kind: Date] = [:]
    private var place: WeatherPlace?
    private var schedule: Task<Void, Never>?
    private var subscription: AnyCancellable?

    init(service: WeatherService = WeatherService()) {
        self.service = service
    }

    func start(with weather: WeatherModel, settings: AppSettings) {
        subscription = weather.$place
            .combineLatest(settings.$showsWeatherAlerts)
            .map { place, isOn in isOn ? place : nil }
            .removeDuplicates()
            .sink { [weak self] in self?.watch($0) }
    }

    func check(_ place: WeatherPlace, at date: Date = Date()) async -> Bool {
        guard let quarters = try? await service.quarters(for: place) else { return false }
        guard !Task.isCancelled, let alert = WeatherAlert.next(in: quarters, at: date, place: place.name) else { return true }
        let related: [WeatherAlert.Kind] = alert.kind == .storm ? [.storm] : [.storm, .rain]
        guard related.allSatisfy({ date.timeIntervalSince(lastAlerts[$0] ?? .distantPast) >= Self.pause }) else { return true }
        lastAlerts[alert.kind] = date
        alerts.send(alert)
        return true
    }

    private func watch(_ newPlace: WeatherPlace?) {
        schedule?.cancel()
        schedule = nil
        guard let newPlace else { return }
        if place != newPlace { lastAlerts = [:] }
        place = newPlace
        schedule = Task { [weak self] in
            while !Task.isCancelled {
                guard let succeeded = await self?.check(newPlace) else { return }
                try? await Task.sleep(for: succeeded ? Self.interval : Self.retryInterval, tolerance: .seconds(30))
            }
        }
    }
}
