import Foundation

enum PlayerError: Error {
    case accessDenied
    case failed(OSStatus)
}

struct PlayerRemote {
    var read: (MusicPlayer, Track?) async throws -> Track? = { player, known in
        try await AppleEvents.perform { try player.currentTrack(known: known) }
    }
    var send: (MusicPlayer, MusicCommand) async throws -> Void = { player, command in
        try await AppleEvents.perform { try player.send(command) }
    }
    var artwork: () async throws -> Data? = {
        try await AppleEvents.perform { try MusicPlayer.appleMusic.artwork() }
    }
}

enum AppleEvents {
    private static let queue = DispatchQueue(label: "pl.michal.OpalApp.players", qos: .userInitiated)
    private static let timeout: TimeInterval = 60

    static func perform<Value>(_ work: @escaping () throws -> Value) async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result { try work() })
            }
        }
    }

    static func get(_ object: NSAppleEventDescriptor, from bundleIdentifier: String) throws -> NSAppleEventDescriptor? {
        try send("core", "getd", to: bundleIdentifier) { $0.setParam(object, forKeyword: "----".code) }
    }

    static func set(_ object: NSAppleEventDescriptor, to value: NSAppleEventDescriptor, in bundleIdentifier: String) throws {
        try send("core", "setd", to: bundleIdentifier) {
            $0.setParam(object, forKeyword: "----".code)
            $0.setParam(value, forKeyword: "data".code)
        }
    }

    @discardableResult
    static func send(_ eventClass: String, _ eventID: String, to bundleIdentifier: String,
                     fill: (NSAppleEventDescriptor) -> Void = { _ in }) throws -> NSAppleEventDescriptor? {
        let event = NSAppleEventDescriptor(eventClass: eventClass.code,
                                           eventID: eventID.code,
                                           targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: bundleIdentifier),
                                           returnID: AEReturnID(kAutoGenerateReturnID),
                                           transactionID: AETransactionID(kAnyTransactionID))
        fill(event)
        do {
            let reply = try event.sendEvent(options: [.waitForReply, .neverInteract], timeout: timeout)
            if let status = reply.paramDescriptor(forKeyword: "errn".code)?.int32Value, status != 0 {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
            }
            return reply.paramDescriptor(forKeyword: "----".code)
        } catch {
            let status = OSStatus((error as NSError).code)
            throw status == OSStatus(errAEEventNotPermitted) ? PlayerError.accessDenied : PlayerError.failed(status)
        }
    }
}

extension NSAppleEventDescriptor {
    func property(_ code: String) -> NSAppleEventDescriptor {
        object("prop", form: "prop", key: NSAppleEventDescriptor(typeCode: code.code))
    }

    func element(_ code: String, at index: Int32) -> NSAppleEventDescriptor {
        object(code, form: "indx", key: NSAppleEventDescriptor(int32: index))
    }

    private func object(_ type: String, form: String, key: NSAppleEventDescriptor) -> NSAppleEventDescriptor {
        let record = NSAppleEventDescriptor.record()
        record.setDescriptor(NSAppleEventDescriptor(typeCode: type.code), forKeyword: "want".code)
        record.setDescriptor(NSAppleEventDescriptor(enumCode: form.code), forKeyword: "form".code)
        record.setDescriptor(key, forKeyword: "seld".code)
        record.setDescriptor(self, forKeyword: "from".code)
        return record.coerce(toDescriptorType: "obj ".code) ?? record
    }
}

extension String {
    var code: FourCharCode {
        utf8.reduce(0) { $0 << 8 | FourCharCode($1) }
    }
}
