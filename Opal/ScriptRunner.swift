import Foundation

enum ScriptError: Error, Equatable {
    case accessDenied
    case failed(String)
}

enum ScriptRunner {
    static func run(_ source: String, arguments: [String] = []) async throws -> String {
        let process = Process()
        let output = Pipe()
        let errors = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source] + arguments
        process.standardOutput = output
        process.standardError = errors
        return try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { process in
                let result = output.fileHandleForReading.readDataToEndOfFile()
                let message = errors.fileHandleForReading.readDataToEndOfFile()
                if process.terminationStatus == 0 {
                    var text = String(decoding: result, as: UTF8.self)
                    if text.hasSuffix("\n") { text.removeLast() }
                    continuation.resume(returning: text)
                } else {
                    let text = String(decoding: message, as: UTF8.self)
                    continuation.resume(throwing: text.contains("-1743") ? ScriptError.accessDenied : .failed(text))
                }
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
