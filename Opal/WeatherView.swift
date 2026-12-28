import SwiftUI

struct WeatherView: View {
    @ObservedObject var model: IslandModel
    @ObservedObject var weather: WeatherModel

    var body: some View {
        Group {
            if model.isEditing {
                PlaceSearch(weather: weather) { model.isEditing = false }
            } else if let current = weather.weather {
                WeatherCard(weather: current, place: weather.place) { model.isEditing = true }
            } else if weather.hasFailed {
                VStack(spacing: 10) {
                    Text("Nie udało się pobrać pogody")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                    Button("Spróbuj ponownie") { weather.load() }
                }
            } else {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .frame(height: 124)
    }
}

private struct WeatherCard: View {
    let weather: Weather
    let place: WeatherPlace
    let onChangePlace: () -> Void
    @State private var isHovered = false

    private var hourStyle: Date.FormatStyle {
        var style = Date.FormatStyle.dateTime.hour(.twoDigits(amPM: .omitted)).locale(.polish)
        style.timeZone = weather.timeZone
        return style
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Button(action: onChangePlace) {
                    HStack(spacing: 4) {
                        Text(place.name)
                            .font(.system(size: 14, weight: .semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8, weight: .bold))
                            .opacity(isHovered ? 1 : 0.6)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { isHovered = $0 }
                .accessibilityHint("Zmienia miasto")
                Text("\(weather.temperature)°")
                    .font(.system(size: 46, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Spacer(minLength: 0)
                Text(weather.condition.title(isDay: weather.isDay))
                    .font(.system(size: 11, weight: .semibold))
                    .minimumScaleFactor(0.8)
                Text("Od \(weather.low)° do \(weather.high)°")
                    .font(.system(size: 11, weight: .medium))
                    .opacity(0.8)
            }
            .lineLimit(1)
            .frame(width: 138, alignment: .leading)
            HStack(spacing: 0) {
                ForEach(Array(weather.hours.dropFirst().prefix(6))) { hour in
                    VStack(spacing: 9) {
                        Text(hour.date.formatted(hourStyle))
                            .font(.system(size: 11, weight: .medium))
                            .opacity(0.8)
                        Image(systemName: hour.condition.symbol(isDay: hour.isDay))
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 17))
                            .frame(height: 22)
                            .accessibilityLabel(hour.condition.title(isDay: hour.isDay))
                        Text("\(hour.temperature)°")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxHeight: .infinity)
            .background(.black.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .foregroundStyle(.white)
        .padding(.leading, 16)
        .padding([.vertical, .trailing], 10)
        .background(
            LinearGradient(colors: weather.condition.sky(isDay: weather.isDay), startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }
}

private struct PlaceSearch: View {
    @ObservedObject var weather: WeatherModel
    let onClose: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.white.opacity(0.5))
                TextField("Wpisz miasto", text: $weather.query)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onSubmit {
                        if let first = weather.places.first { choose(first) }
                    }
                Button("Anuluj", action: close)
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            if weather.places.isEmpty {
                Text(weather.searchMessage ?? "Dane pogodowe: Open-Meteo")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.4))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                    ForEach(weather.places) { place in
                        PlaceButton(place: place) { choose(place) }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .onAppear { isFocused = true }
        .onExitCommand(perform: close)
        .onDisappear { weather.query = "" }
    }

    private func choose(_ place: WeatherPlace) {
        weather.select(place)
        onClose()
    }

    private func close() {
        onClose()
    }
}

private struct PlaceButton: View {
    let place: WeatherPlace
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(place.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(place.region)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .frame(height: 37)
            .background(.white.opacity(isHovered ? 0.2 : 0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
