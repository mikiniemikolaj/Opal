import AudioToolbox
import CoreAudio

struct AudioDevice: Identifiable, Equatable {
    let id: AudioObjectID
    let name: String
    let transport: UInt32
    let isHeadphones: Bool
    var uid = ""

    var isBluetooth: Bool {
        [kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE].contains(transport)
    }

    var symbol: String {
        if isHeadphones { return "headphones" }
        return switch transport {
        case kAudioDeviceTransportTypeBuiltIn: "laptopcomputer"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: "headphones"
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort: "display"
        case kAudioDeviceTransportTypeAirPlay: "airplayaudio"
        default: "hifispeaker.fill"
        }
    }
}

enum AudioHardware {
    static let system = AudioObjectID(kAudioObjectSystemObject)
    static let devices = address(kAudioHardwarePropertyDevices)
    static let defaultOutput = address(kAudioHardwarePropertyDefaultOutputDevice)
    static let volume = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, kAudioDevicePropertyScopeOutput)
    static let mute = address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput)

    private static let headphonesSource: UInt32 = 0x6864_706E

    static func outputDevices() -> [AudioDevice] {
        deviceIDs().compactMap { id in
            let canBeDefault = address(kAudioDevicePropertyDeviceCanBeDefaultDevice, kAudioDevicePropertyScopeOutput)
            guard read(canBeDefault, of: id, initial: UInt32(0)) == 1, let name = string(kAudioObjectPropertyName, of: id) else { return nil }
            let transport = read(address(kAudioDevicePropertyTransportType), of: id, initial: UInt32(0)) ?? 0
            let source = read(address(kAudioDevicePropertyDataSource, kAudioDevicePropertyScopeOutput), of: id, initial: UInt32(0))
            return AudioDevice(id: id, name: name, transport: transport, isHeadphones: source == headphonesSource,
                               uid: string(kAudioDevicePropertyDeviceUID, of: id) ?? "")
        }
    }

    static func currentOutput() -> AudioObjectID? {
        read(defaultOutput, of: system, initial: AudioObjectID(kAudioObjectUnknown))
            .flatMap { $0 == kAudioObjectUnknown ? nil : $0 }
    }

    static func isSettable(_ property: AudioObjectPropertyAddress, of id: AudioObjectID) -> Bool {
        var property = property
        var settable: DarwinBoolean = false
        return AudioObjectHasProperty(id, &property)
            && AudioObjectIsPropertySettable(id, &property, &settable) == noErr
            && settable.boolValue
    }

    static func read<Value: BitwiseCopyable>(_ property: AudioObjectPropertyAddress, of id: AudioObjectID, initial: Value) -> Value? {
        var property = property
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        guard AudioObjectHasProperty(id, &property),
              AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    @discardableResult
    static func write<Value: BitwiseCopyable>(_ value: Value, to property: AudioObjectPropertyAddress, of id: AudioObjectID) -> Bool {
        var property = property
        var value = value
        return AudioObjectSetPropertyData(id, &property, 0, nil, UInt32(MemoryLayout<Value>.size), &value) == noErr
    }

    private static func deviceIDs() -> [AudioObjectID] {
        var property = devices
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &property, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &property, 0, nil, &size, &ids) == noErr else { return [] }
        return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    private static func string(_ selector: AudioObjectPropertySelector, of id: AudioObjectID) -> String? {
        var property = address(selector)
        var text: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, &text) == noErr else { return nil }
        return text?.takeRetainedValue() as String?
    }

    private static func address(_ selector: AudioObjectPropertySelector,
                                _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
}
