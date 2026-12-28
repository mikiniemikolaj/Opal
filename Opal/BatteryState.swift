import Foundation
import IOKit.ps

struct BatteryState: Equatable {
    let percent: Int
    let isPluggedIn: Bool

    static func current() -> BatteryState? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return nil
        }
        for source in sources {
            guard let details = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  details[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let capacity = details[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = details[kIOPSMaxCapacityKey] as? Int,
                  maximum > 0 else { continue }
            let percent = Int((Double(capacity) / Double(maximum) * 100).rounded())
            return BatteryState(percent: min(max(percent, 0), 100),
                                isPluggedIn: details[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue)
        }
        return nil
    }
}

struct BatteryNotice: Equatable {
    enum Kind {
        case pluggedIn
        case unplugged
        case low
    }

    let kind: Kind
    let percent: Int
}

struct BatteryNoticeRules {
    static let lowLevels = [20, 10]

    private var previous: BatteryState?
    private var warnedLevel: Int?

    mutating func notice(for state: BatteryState) -> BatteryNotice? {
        let level = state.isPluggedIn ? nil : Self.lowLevels.last { state.percent <= $0 }
        defer {
            previous = state
            if state.isPluggedIn {
                warnedLevel = nil
            } else if let level {
                warnedLevel = min(level, warnedLevel ?? level)
            }
        }
        guard let previous else { return nil }
        if let level, level < warnedLevel ?? .max {
            return BatteryNotice(kind: .low, percent: state.percent)
        }
        guard previous.isPluggedIn != state.isPluggedIn else { return nil }
        return BatteryNotice(kind: state.isPluggedIn ? .pluggedIn : .unplugged, percent: state.percent)
    }
}
