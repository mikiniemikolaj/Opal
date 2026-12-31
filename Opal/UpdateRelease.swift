import Foundation

struct AppVersion: Comparable, CustomStringConvertible {
    let parts: [Int]

    init?(_ text: String) {
        let numbers = text.hasPrefix("v") ? text.dropFirst() : Substring(text)
        let parts = numbers.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard (1...4).contains(parts.count), parts.allSatisfy({ ($0 ?? -1) >= 0 }) else { return nil }
        self.parts = parts.compactMap { $0 }
    }

    var description: String {
        parts.map(String.init).joined(separator: ".")
    }

    private var padded: [Int] {
        parts + Array(repeating: 0, count: 4 - parts.count)
    }

    static func == (first: AppVersion, second: AppVersion) -> Bool {
        first.padded == second.padded
    }

    static func < (first: AppVersion, second: AppVersion) -> Bool {
        first.padded.lexicographicallyPrecedes(second.padded)
    }

    static var current: AppVersion {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String).flatMap(AppVersion.init) ?? AppVersion("0")!
    }
}

struct AppRelease: Equatable {
    let version: AppVersion
    let page: URL
    let download: URL
    let checksum: String
    var notes = ""
}

struct ReleaseFeed {
    static let address = URL(string: "https://api.github.com/repos/mikiniemikolaj/Opal/releases/latest")!

    var fetch: () async throws -> Data = {
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let response = response as? HTTPURLResponse, response.statusCode != 200 { throw URLError(.badServerResponse) }
        return data
    }

    func latest() async throws -> AppRelease {
        guard let release = Self.release(from: try await fetch()) else { throw URLError(.cannotParseResponse) }
        return release
    }

    static func release(from data: Data, scheme: String? = address.scheme) -> AppRelease? {
        guard let entry = try? JSONDecoder().decode(Entry.self, from: data),
              !entry.draft, !entry.prerelease,
              let version = AppVersion(entry.tag_name),
              entry.html_url.scheme == scheme,
              let file = entry.assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") }),
              file.browser_download_url.scheme == scheme,
              let digest = file.digest, digest.hasPrefix("sha256:") else { return nil }
        let checksum = digest.dropFirst(7).lowercased()
        guard checksum.count == 64, checksum.allSatisfy(\.isHexDigit) else { return nil }
        return AppRelease(version: version, page: entry.html_url, download: file.browser_download_url, checksum: checksum, notes: entry.body ?? "")
    }

    private struct Entry: Decodable {
        struct File: Decodable {
            let name: String
            let digest: String?
            let browser_download_url: URL
        }

        let tag_name: String
        let html_url: URL
        let body: String?
        let draft: Bool
        let prerelease: Bool
        let assets: [File]
    }
}
