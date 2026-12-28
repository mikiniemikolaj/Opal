import Foundation

struct Headphones: Equatable {
    let uid: String
    let name: String
    var info = BluetoothInfo()

    var symbol: String {
        if info.isSpeaker { return "hifispeaker.fill" }
        let name = name.lowercased()
        if name.contains("airpods max") { return "airpodsmax" }
        if name.contains("airpods pro") { return "airpodspro" }
        if name.contains("airpods") { return "airpods" }
        return "headphones"
    }
}

struct BluetoothInfo: Equatable {
    var isSpeaker = false
    var main: Int?
    var left: Int?
    var right: Int?
    var chargingCase: Int?

    var lowest: Int? {
        [main, left, right].compactMap { $0 }.min()
    }
}

struct BluetoothReport {
    private let byAddress: [String: BluetoothInfo]
    private let byName: [String: BluetoothInfo]

    init(json: Data) {
        var byAddress: [String: BluetoothInfo] = [:]
        var byName: [String: BluetoothInfo] = [:]
        let root = try? JSONSerialization.jsonObject(with: json) as? [String: Any]
        for controller in root?["SPBluetoothDataType"] as? [[String: Any]] ?? [] {
            for entry in controller["device_connected"] as? [[String: Any]] ?? [] {
                for (name, value) in entry {
                    guard let details = value as? [String: Any] else { continue }
                    let info = Self.info(from: details)
                    byName[name] = info
                    if let address = details["device_address"] as? String {
                        byAddress[Self.normalized(address)] = info
                    }
                }
            }
        }
        self.byAddress = byAddress
        self.byName = byName
    }

    func info(uid: String, name: String) -> BluetoothInfo? {
        byAddress[Self.normalized(String(uid.prefix(17)))] ?? byName[name]
    }

    private static func normalized(_ address: String) -> String {
        address.uppercased().replacingOccurrences(of: "-", with: ":")
    }

    private static func info(from details: [String: Any]) -> BluetoothInfo {
        func level(_ part: String) -> Int? {
            guard let text = details["device_batteryLevel\(part)"] as? String,
                  let percent = Int(text.trimmingCharacters(in: CharacterSet(charactersIn: "% "))),
                  (0...100).contains(percent) else { return nil }
            return percent
        }
        return BluetoothInfo(isSpeaker: details["device_minorType"] as? String == "Speaker",
                             main: level("Main"),
                             left: level("Left"),
                             right: level("Right"),
                             chargingCase: level("Case"))
    }

    static func load() async -> BluetoothReport {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            let output = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
            process.arguments = ["SPBluetoothDataType", "-json"]
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else { return BluetoothReport(json: Data()) }
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return BluetoothReport(json: data)
        }.value
    }
}
