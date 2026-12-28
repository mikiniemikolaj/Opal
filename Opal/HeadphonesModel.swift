import Combine
import Foundation

@MainActor
final class HeadphonesModel: ObservableObject {
    @Published private(set) var connected: [Headphones] = []
    let arrivals = PassthroughSubject<Headphones, Never>()

    private static let reconnectPause: TimeInterval = 10

    private let loadReport: () async -> BluetoothReport
    private let retryDelays: [Duration]
    private var knowsDevices = false
    private var lastSeen: [String: Date] = [:]
    private var refreshTask: Task<Void, Never>?
    private var subscription: AnyCancellable?

    init(retryDelays: [Duration] = [.milliseconds(300), .seconds(1), .seconds(2), .seconds(4)],
         loadReport: @escaping () async -> BluetoothReport = BluetoothReport.load) {
        self.retryDelays = retryDelays
        self.loadReport = loadReport
    }

    func start(with audio: AudioModel) {
        audio.start()
        update(audio.devices)
        subscription = audio.$devices
            .dropFirst()
            .sink { [weak self] in self?.update($0) }
    }

    func update(_ devices: [AudioDevice]) {
        let now = Date()
        let previous = connected
        for item in previous { lastSeen[item.uid] = now }
        let current = devices.filter(\.isBluetooth).map { device in
            previous.first { $0.uid == device.uid } ?? Headphones(uid: device.uid, name: device.name)
        }
        guard current != previous || !knowsDevices else { return }
        connected = current
        let added = current.filter { item in
            !previous.contains { $0.uid == item.uid }
                && now.timeIntervalSince(lastSeen[item.uid] ?? .distantPast) > Self.reconnectPause
        }
        if knowsDevices, let new = added.first { arrivals.send(new) }
        knowsDevices = true
        load(delays: retryDelays)
    }

    func refresh() {
        guard refreshTask == nil else { return }
        load(delays: [.zero])
    }

    private func load(delays: [Duration]) {
        refreshTask?.cancel()
        refreshTask = nil
        guard !connected.isEmpty else { return }
        refreshTask = Task { [weak self] in
            for delay in delays {
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled, let report = await self?.loadReport() else { return }
                guard !Task.isCancelled, let self else { return }
                self.apply(report)
                if self.connected.allSatisfy({ $0.info.lowest != nil }) { break }
            }
            self?.refreshTask = nil
        }
    }

    private func apply(_ report: BluetoothReport) {
        let updated = connected.map { item in
            var item = item
            item.info = report.info(uid: item.uid, name: item.name) ?? item.info
            return item
        }
        if updated != connected { connected = updated }
    }
}
