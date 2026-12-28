import Foundation

struct LyricLine: Equatable, Identifiable {
    let id: Int
    let time: TimeInterval
    let text: String
}

struct Lyrics: Equatable {
    let lines: [LyricLine]

    init?(lrc: String) {
        var entries: [(time: TimeInterval, text: String)] = []
        for row in lrc.components(separatedBy: .newlines) {
            var rest = Substring(row)
            var times: [TimeInterval] = []
            while rest.hasPrefix("["), let end = rest.firstIndex(of: "]") {
                if let time = Self.seconds(rest[rest.index(after: rest.startIndex)..<end]) {
                    times.append(time)
                }
                rest = rest[rest.index(after: end)...]
            }
            let text = rest.trimmingCharacters(in: .whitespaces)
            entries += times.map { ($0, text) }
        }
        let sorted = entries.enumerated().sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }
        var lines: [LyricLine] = []
        for (_, entry) in sorted where !(entry.text.isEmpty && lines.last?.text.isEmpty ?? true) {
            lines.append(LyricLine(id: lines.count, time: entry.time, text: entry.text))
        }
        guard lines.contains(where: { !$0.text.isEmpty }) else { return nil }
        self.lines = lines
    }

    func index(at position: TimeInterval) -> Int? {
        lines.lastIndex { $0.time <= position }
    }

    private static func seconds(_ tag: Substring) -> TimeInterval? {
        let parts = tag.split(separator: ":")
        guard parts.count == 2, let minutes = Double(parts[0]), let seconds = Double(parts[1]) else { return nil }
        return minutes * 60 + seconds
    }
}

struct LyricsService {
    var fetch: (URLRequest) async throws -> (Data, Int) = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    func lyrics(for track: Track) async throws -> Lyrics? {
        guard !track.artist.isEmpty, !track.id.hasPrefix("spotify:episode") else { return nil }
        let title = Self.cleaned(track.title)
        let exact = try await get("get", [
            "artist_name": track.artist,
            "track_name": title,
            "duration": String(Int(track.duration.rounded()))
        ])
        if let exact, let entry = try? JSONDecoder().decode(Entry.self, from: exact),
           let lyrics = entry.syncedLyrics.flatMap(Lyrics.init) {
            return lyrics
        }
        guard let found = try await get("search", ["artist_name": track.artist, "track_name": title]) else { return nil }
        let entries = (try? JSONDecoder().decode([Entry].self, from: found)) ?? []
        return entries
            .filter { abs($0.duration - track.duration) <= 4 }
            .sorted { abs($0.duration - track.duration) < abs($1.duration - track.duration) }
            .lazy
            .compactMap { $0.syncedLyrics.flatMap(Lyrics.init) }
            .first
    }

    static func cleaned(_ title: String) -> String {
        title
            .replacingOccurrences(of: #"\s*[\(\[](feat|ft|with)\b[^\)\]]*[\)\]]"#, with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: #"\s+-\s+.*(remaster|version|edit|mono|stereo).*$"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespaces)
    }

    private func get(_ path: String, _ query: [String: String]) async throws -> Data? {
        var components = URLComponents(string: "https://lrclib.net/api/\(path)")
        components?.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        let encoded = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = encoded
        guard let url = components?.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue("LyricsClient/1.0", forHTTPHeaderField: "User-Agent")
        let (data, status) = try await fetch(request)
        if status == 404 { return nil }
        guard status == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    private struct Entry: Decodable {
        let duration: Double
        let syncedLyrics: String?
    }
}
