import AppKit
import CryptoKit
import Security

enum UpdateError: Error {
    case damagedFile
    case wrongApp
    case cannotReplace
}

struct UpdateInstaller {
    let app: URL
    let identifier: String

    init(app: URL = Bundle.main.bundleURL, identifier: String = Bundle.main.bundleIdentifier ?? "") {
        self.app = app.resolvingSymlinksInPath()
        self.identifier = identifier
    }

    var canInstall: Bool {
        LoginItem.isInstalled(at: app)
            && FileManager.default.isWritableFile(atPath: app.path)
            && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    func download(_ release: AppRelease) async throws -> URL {
        let (file, response) = try await URLSession.shared.download(from: release.download)
        if let response = response as? HTTPURLResponse, response.statusCode != 200 { throw URLError(.badServerResponse) }
        guard try Self.checksum(of: file) == release.checksum else {
            try? FileManager.default.removeItem(at: file)
            throw UpdateError.damagedFile
        }
        return file
    }

    func install(_ image: URL, version: AppVersion) async throws {
        let files = FileManager.default
        defer { try? files.removeItem(at: image) }
        let folder = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: folder) }
        let staged = folder.appendingPathComponent(app.lastPathComponent)
        try await unpack(image, to: staged, in: folder)
        try verify(staged, version: version)
        try swap(staged)
        do {
            try await launch()
        } catch {
            try swap(staged)
            throw error
        }
    }

    func verify(_ candidate: URL, version: AppVersion) throws {
        guard let info = NSDictionary(contentsOf: candidate.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == identifier,
              (info["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init) == version else { throw UpdateError.wrongApp }
        var code: SecStaticCode?
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        guard SecStaticCodeCreateWithPath(candidate as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, flags, nil) == errSecSuccess else { throw UpdateError.damagedFile }
    }

    private func unpack(_ image: URL, to staged: URL, in folder: URL) async throws {
        let volume = folder.appendingPathComponent("volume")
        try FileManager.default.createDirectory(at: volume, withIntermediateDirectories: true)
        try await Self.run("/usr/bin/hdiutil", ["attach", image.path, "-readonly", "-nobrowse", "-noautoopen", "-mountpoint", volume.path])
        let result = Result { try FileManager.default.copyItem(at: volume.appendingPathComponent("Opal.app"), to: staged) }
        try? await Self.run("/usr/bin/hdiutil", ["detach", volume.path, "-force"])
        try result.get()
    }

    private func swap(_ staged: URL) throws {
        guard renamex_np(staged.path, app.path, UInt32(RENAME_SWAP)) == 0 else { throw UpdateError.cannotReplace }
    }

    private func launch() async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.activates = false
        configuration.addsToRecentItems = false
        try await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
    }

    static func checksum(of file: URL) throws -> String {
        SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe)).map { String(format: "%02x", $0) }.joined()
    }

    private static func run(_ tool: String, _ arguments: [String]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = arguments
            process.standardInput = FileHandle.nullDevice
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            process.terminationHandler = { process in
                continuation.resume(with: process.terminationStatus == 0 ? .success(()) : .failure(UpdateError.damagedFile))
            }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: error)
            }
        }
    }
}
