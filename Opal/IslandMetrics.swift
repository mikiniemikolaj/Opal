import AppKit

struct IslandMetrics: Equatable {
    static let expandedSize = CGSize(width: 520, height: 190)
    static let shadowMargin: CGFloat = 24
    static let activityWidth: CGFloat = 36
    static let timerWidth: CGFloat = 54
    static let reminderWidth: CGFloat = 430
    static let reminderHeight: CGFloat = 64
    static let noticeWidth: CGFloat = 92

    let screenFrame: CGRect
    let notchSize: CGSize

    func islandFrame(for state: IslandState) -> CGRect {
        frame(for: islandSize(for: state))
    }

    func windowFrame(for state: IslandState) -> CGRect {
        let size = islandSize(for: state)
        guard state.isOpen else { return frame(for: size) }
        return frame(for: CGSize(width: size.width + Self.shadowMargin * 2, height: size.height + Self.shadowMargin))
    }

    func islandSize(for state: IslandState) -> CGSize {
        guard !state.isExpanded else { return Self.expandedSize }
        guard state.reminder == nil else {
            return CGSize(width: Self.reminderWidth, height: notchSize.height + Self.reminderHeight)
        }
        return CGSize(width: notchSize.width + (state.sideWidth + IslandShape.collapsedTopRadius) * 2,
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
