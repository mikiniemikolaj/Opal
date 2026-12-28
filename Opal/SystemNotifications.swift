import Combine
import Foundation

final class SystemNotifications: NSObject {
    let received = PassthroughSubject<Notification.Name, Never>()

    init(names: [Notification.Name]) {
        super.init()
        for name in names {
            DistributedNotificationCenter.default().addObserver(self,
                                                                selector: #selector(receive),
                                                                name: name,
                                                                object: nil,
                                                                suspensionBehavior: .deliverImmediately)
        }
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func receive(_ notification: Notification) {
        received.send(notification.name)
    }
}
