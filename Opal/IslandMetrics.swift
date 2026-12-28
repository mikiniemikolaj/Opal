import AppKit

struct IslandMetrics: Equatable {
    static let expandedSize = CGSize(width: 520, height: 172)
    static let shadowMargin: CGFloat = 24
    static let activityWidth: CGFloat = 36

    let screenFrame: CGRect
    let notchSize: CGSize

    func collapsedFrame(showsActivity: Bool) -> CGRect {
        frame(for: collapsedSize(showsActivity: showsActivity))
    }

    var expandedFrame: CGRect {
        frame(for: Self.expandedSize)
    }

    var expandedWindowFrame: CGRect {
        frame(for: CGSize(width: Self.expandedSize.width + Self.shadowMargin * 2,
                          height: Self.expandedSize.height + Self.shadowMargin))
    }

    func collapsedSize(showsActivity: Bool) -> CGSize {
        let activity = showsActivity ? Self.activityWidth * 2 : 0
        return CGSize(width: notchSize.width + activity + IslandShape.collapsedTopRadius * 2,
               height: notchSize.height)
    }

    private func frame(for size: CGSize) -> CGRect {
        CGRect(x: screenFrame.midX - size.width / 2,
               y: screenFrame.maxY - size.height,
               width: size.width,
               height: size.height)
    }
}

extension IslandMetrics {
    @MainActor
    static func current() -> IslandMetrics? {
        let screens = NSScreen.screens
        guard let screen = screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? screens.first else {
            return nil
        }
        return IslandMetrics(screenFrame: screen.frame, notchSize: notchSize(of: screen))
    }

    @MainActor
    private static func notchSize(of screen: NSScreen) -> CGSize {
        if screen.safeAreaInsets.top > 0,
           let left = screen.auxiliaryTopLeftArea,
           let right = screen.auxiliaryTopRightArea {
            return CGSize(width: screen.frame.width - left.width - right.width,
                          height: screen.safeAreaInsets.top)
        }
        let menuBarHeight = screen.frame.maxY - screen.visibleFrame.maxY
        return CGSize(width: 180, height: max(menuBarHeight, 24))
    }
}
