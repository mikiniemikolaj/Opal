import Combine
import CoreAudio
import Foundation

@MainActor
final class AudioModel: ObservableObject {
    @Published private(set) var devices: [AudioDevice] = []
    @Published private(set) var currentID: AudioObjectID?
    @Published private(set) var volume: Double?
    @Published private(set) var isMuted = false

    private var systemListener: AudioObjectPropertyListenerBlock?
    private var deviceListener: AudioObjectPropertyListenerBlock?
    private var observedID: AudioObjectID?

    func start() {
        guard systemListener == nil else { return }
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        systemListener = listener
        for property in [AudioHardware.devices, AudioHardware.defaultOutput] {
            var property = property
            AudioObjectAddPropertyListenerBlock(AudioHardware.system, &property, .main, listener)
        }
        refresh()
    }

    func select(_ device: AudioDevice) {
        AudioHardware.write(device.id, to: AudioHardware.defaultOutput, of: AudioHardware.system)
        refresh()
    }

    func setVolume(_ value: Double) {
        guard let currentID, volume != nil else { return }
        let value = min(max(value, 0), 1)
        AudioHardware.write(Float32(value), to: AudioHardware.volume, of: currentID)
        if isMuted, value > 0 {
            AudioHardware.write(UInt32(0), to: AudioHardware.mute, of: currentID)
        }
        refreshVolume()
    }

    func toggleMute() {
        guard let currentID, AudioHardware.isSettable(AudioHardware.mute, of: currentID) else { return }
        AudioHardware.write(UInt32(isMuted ? 0 : 1), to: AudioHardware.mute, of: currentID)
        refreshVolume()
    }

    private func refresh() {
        let devices = AudioHardware.outputDevices()
        if self.devices != devices { self.devices = devices }
        let currentID = AudioHardware.currentOutput()
        if self.currentID != currentID { self.currentID = currentID }
        observe(currentID)
        refreshVolume()
    }

    private func refreshVolume() {
        var volume: Double?
        var isMuted = false
        if let currentID {
            if AudioHardware.isSettable(AudioHardware.volume, of: currentID) {
                volume = AudioHardware.read(AudioHardware.volume, of: currentID, initial: Float32(0)).map(Double.init)
            }
            isMuted = AudioHardware.read(AudioHardware.mute, of: currentID, initial: UInt32(0)) == 1
        }
        if self.volume != volume { self.volume = volume }
        if self.isMuted != isMuted { self.isMuted = isMuted }
    }

    private func observe(_ id: AudioObjectID?) {
        guard id != observedID else { return }
        if let observedID, let deviceListener {
            for property in [AudioHardware.volume, AudioHardware.mute] {
                var property = property
                AudioObjectRemovePropertyListenerBlock(observedID, &property, .main, deviceListener)
            }
        }
        observedID = id
        deviceListener = nil
        guard let id else { return }
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.refreshVolume() }
        }
        deviceListener = listener
        for property in [AudioHardware.volume, AudioHardware.mute] {
            var property = property
            AudioObjectAddPropertyListenerBlock(id, &property, .main, listener)
        }
    }
}
