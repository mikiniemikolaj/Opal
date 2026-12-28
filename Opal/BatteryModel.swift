import Combine
import Foundation
import IOKit.ps

@MainActor
final class BatteryModel: ObservableObject {
    @Published private(set) var state: BatteryState?
    let notices = PassthroughSubject<BatteryNotice, Never>()

    private var rules = BatteryNoticeRules()
    private var source: CFRunLoopSource?

    func start() {
        guard source == nil else { return }
        update(BatteryState.current())
        let context = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let model = Unmanaged<BatteryModel>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { model.update(BatteryState.current()) }
        }, context)?.takeRetainedValue()
        if let source {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
    }

    func update(_ newState: BatteryState?) {
        guard newState != state else { return }
        state = newState
        if let newState, let notice = rules.notice(for: newState) {
            notices.send(notice)
        }
    }

    deinit {
        if let source {
            CFRunLoopSourceInvalidate(source)
        }
    }
}
