import AppKit

struct IslandMetrics: Equatable {
    static let expandedPadding: CGFloat = 34
    static let tabWidth: CGFloat = 30
    static let tabSpacing: CGFloat = 4
    private static let expandedSideWidth: CGFloat = 194
    static let shadowMargin: CGFloat = 24
    static let activityWidth: CGFloat = 36
    static let timerWidth: CGFloat = 54
    static let bannerWidth: CGFloat = 430
    static let bannerHeight: CGFloat = 64
    static let noticeWidth: CGFloat = 92

    let screenFrame: CGRect
    let notchSize: CGSize

    var expandedSize: CGSize {
        CGSize(width: max(520, ((notchSize.width + Self.expandedSideWidth * 2) / 2).rounded(.up) * 2), height: 190)
    }

    var tabsBeforeNotch: Int {
        let space = (expandedSize.width - notchSize.width) / 2 - Self.expandedPadding
        return Int((space + Self.tabSpacing) / (Self.tabWidth + Self.tabSpacing))
    }

    func islandFrame(for state: IslandState) -> CGRect {
        frame(for: islandSize(for: state))
    }

    func windowFrame(for state: IslandState) -> CGRect {
        let size = islandSize(for: state)
        guard state.isOpen else { return frame(for: size) }
        return frame(for: CGSize(width: size.width + Self.shadowMargin * 2, height: size.height + Self.shadowMargin))
    }

    func islandSize(for state: IslandState) -> CGSize {
        guard !state.isExpanded else { return expandedSize }
        guard state.banner == nil else {
            return CGSize(width: Self.bannerWidth, height: notchSize.height + Self.bannerHeight)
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
    static var islandScreen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.screens.first
    }

    @MainActor
    static func current() -> IslandMetrics? {
        guard let screen = islandScreen else { return nil }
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
