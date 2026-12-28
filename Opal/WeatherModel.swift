import Combine
import Foundation

@MainActor
final class WeatherModel: ObservableObject {
    @Published private(set) var place: WeatherPlace
    @Published private(set) var weather: Weather?
    @Published private(set) var hasFailed = false
    @Published private(set) var places: [WeatherPlace] = []
    @Published private(set) var searchMessage: String?
    @Published var query = "" {
        didSet { if query != oldValue { search() } }
    }

    private static let placeKey = "weatherPlace"
    private let service: WeatherService
    private let defaults: UserDefaults
    private var loadedAt: Date?
    private var loadTask: Task<Void, Never>?
    private var searchTask: Task<Void, Never>?

    init(service: WeatherService = WeatherService(), defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        place = defaults.data(forKey: Self.placeKey)
            .flatMap { try? JSONDecoder().decode(WeatherPlace.self, from: $0) } ?? .warsaw
    }

    func refreshIfNeeded() {
        if let loadedAt, Date().timeIntervalSince(loadedAt) < 15 * 60 { return }
        guard loadTask == nil else { return }
        load()
    }

    func select(_ place: WeatherPlace) {
        query = ""
        guard place != self.place else { return }
        self.place = place
        defaults.set(try? JSONEncoder().encode(place), forKey: Self.placeKey)
        weather = nil
        load()
    }

    func load() {
        loadTask?.cancel()
        hasFailed = false
        loadedAt = nil
        let place = place
        loadTask = Task {
            let result = try? await service.weather(for: place)
            guard !Task.isCancelled else { return }
            if let result {
                weather = result
                loadedAt = Date()
            } else {
                hasFailed = true
            }
            loadTask = nil
        }
    }

    private func search() {
        searchTask?.cancel()
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        searchMessage = nil
        guard text.count >= 2 else {
            places = []
            return
        }
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let found = try? await service.places(matching: text)
            guard !Task.isCancelled else { return }
            places = found ?? []
            if found == nil {
                searchMessage = "Brak połączenia"
            } else if places.isEmpty {
                searchMessage = "Nie znaleziono miasta"
            }
        }
    }
}
