import Foundation

struct WeatherPlace: Codable, Equatable, Identifiable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    var admin1: String?
    var country: String?

    var region: String {
        [admin1, country].compactMap { $0 }.joined(separator: ", ")
    }

    static let warsaw = WeatherPlace(id: 756135, name: "Warszawa", latitude: 52.2298, longitude: 21.0118)
}

struct HourForecast: Equatable, Identifiable {
    let date: Date
    let temperature: Int
    let condition: WeatherCondition
    let isDay: Bool

    var id: Date { date }
}

struct Weather: Equatable {
    let temperature: Int
    let high: Int
    let low: Int
    let condition: WeatherCondition
    let isDay: Bool
    let hours: [HourForecast]
    let timeZone: TimeZone
}

struct WeatherService {
    var fetch: (URL) async throws -> Data = { url in
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    func weather(for place: WeatherPlace) async throws -> Weather {
        let data = try await fetch(url("https://api.open-meteo.com/v1/forecast", [
            "latitude": String(place.latitude),
            "longitude": String(place.longitude),
            "current": "temperature_2m,weather_code,is_day",
            "hourly": "temperature_2m,weather_code,is_day",
            "daily": "temperature_2m_max,temperature_2m_min",
            "forecast_hours": "7",
            "forecast_days": "1",
            "timeformat": "unixtime",
            "timezone": "auto"
        ]))
        return try Self.weather(from: data)
    }

    func quarters(for place: WeatherPlace) async throws -> [QuarterForecast] {
        let data = try await fetch(url("https://api.open-meteo.com/v1/forecast", [
            "latitude": String(place.latitude),
            "longitude": String(place.longitude),
            "minutely_15": "precipitation,weather_code",
            "forecast_minutely_15": "8",
            "timeformat": "unixtime"
        ]))
        return try Self.quarters(from: data)
    }

    func places(matching query: String) async throws -> [WeatherPlace] {
        let data = try await fetch(url("https://geocoding-api.open-meteo.com/v1/search", [
            "name": query,
            "count": "4",
            "language": "pl"
        ]))
        return try JSONDecoder().decode(PlacesResponse.self, from: data).results ?? []
    }

    static func quarters(from data: Data) throws -> [QuarterForecast] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let values = try decoder.decode(QuartersResponse.self, from: data).minutely_15
        let count = min(values.time.count, values.precipitation.count, values.weather_code.count)
        return (0..<count).compactMap { index in
            guard let precipitation = values.precipitation[index], let code = values.weather_code[index] else { return nil }
            return QuarterForecast(end: values.time[index], precipitation: precipitation, condition: WeatherCondition(code: code))
        }
    }

    static func weather(from data: Data) throws -> Weather {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let response = try decoder.decode(ForecastResponse.self, from: data)
        let hourly = response.hourly
        let count = [hourly.time.count, hourly.temperature_2m.count, hourly.weather_code.count, hourly.is_day.count].min() ?? 0
        let hours = (0..<count).map {
            HourForecast(date: hourly.time[$0],
                         temperature: Int(hourly.temperature_2m[$0].rounded()),
                         condition: WeatherCondition(code: hourly.weather_code[$0]),
                         isDay: hourly.is_day[$0] == 1)
        }
        let temperature = Int(response.current.temperature_2m.rounded())
        return Weather(temperature: temperature,
                       high: response.daily.temperature_2m_max.first.map { Int($0.rounded()) } ?? temperature,
                       low: response.daily.temperature_2m_min.first.map { Int($0.rounded()) } ?? temperature,
                       condition: WeatherCondition(code: response.current.weather_code),
                       isDay: response.current.is_day == 1,
                       hours: hours,
                       timeZone: TimeZone(identifier: response.timezone) ?? .current)
    }

    private func url(_ base: String, _ query: [String: String]) throws -> URL {
        var components = URLComponents(string: base)
        components?.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = components?.url else { throw URLError(.badURL) }
        return url
    }
}

private struct PlacesResponse: Decodable {
    let results: [WeatherPlace]?
}

private struct QuartersResponse: Decodable {
    struct Values: Decodable {
        let time: [Date]
        let precipitation: [Double?]
        let weather_code: [Int?]
    }

    let minutely_15: Values
}

private struct ForecastResponse: Decodable {
    struct Current: Decodable {
        let temperature_2m: Double
        let weather_code: Int
        let is_day: Int
    }

    struct Hourly: Decodable {
        let time: [Date]
        let temperature_2m: [Double]
        let weather_code: [Int]
        let is_day: [Int]
    }

    struct Daily: Decodable {
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
    }

    let timezone: String
    let current: Current
    let hourly: Hourly
    let daily: Daily
}
