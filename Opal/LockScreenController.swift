import AppKit
import Combine
import SwiftUI

@MainActor
final class LockScreenController {
    static let enabledKey = "lockScreenMusic"

    private static let locked = Notification.Name("com.apple.screenIsLocked")
    private static let unlocked = Notification.Name("com.apple.screenIsUnlocked")

    private let music: MusicModel
    private let lyrics: LyricsModel
    private let notifications = SystemNotifications(names: [locked, unlocked])
    private lazy var space = LockScreenSpace()
    private var subscriptions = Set<AnyCancellable>()
    private var isLocked = false
    private var backdrops: [LockScreenBackdropView] = []
    private(set) var panels: [NSPanel] = []

    init(music: MusicModel, lyrics: LyricsModel) {
        self.music = music
        self.lyrics = lyrics
        UserDefaults.standard.register(defaults: [Self.enabledKey: true])
    }

    func start() {
        notifications.received
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.setLocked($0 == Self.locked) }
            .store(in: &subscriptions)
        music.$track
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.update() }
            .store(in: &subscriptions)
        music.$cover
            .receive(on: DispatchQueue.main)
            .sink { [weak self] cover in self?.backdrops.forEach { $0.cover = cover } }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.screensChanged() }
            .store(in: &subscriptions)
    }

    func setLocked(_ locked: Bool) {
        isLocked = locked
        if locked { music.refresh() }
        update()
    }

    private func update() {
        guard isLocked, let track = music.track, UserDefaults.standard.bool(forKey: Self.enabledKey) else {
            hide()
            return
        }
        if panels.isEmpty, track.isPlaying { show() }
        if !panels.isEmpty, LockScreenStyle.current.showsLyrics { lyrics.load(for: track) }
    }

    private func screensChanged() {
        guard !panels.isEmpty else { return }
        hide()
        show()
    }

    private func show() {
        guard let space else { return }
        let style = LockScreenStyle.current
        for screen in NSScreen.screens {
            let backdrop = LockScreenBackdropView()
            backdrop.cover = music.cover
            let clock = NSHostingView(rootView: LockScreenClockView(height: screen.frame.height))
            clock.sizingOptions = []
            clock.autoresizingMask = [.width, .height]
            clock.frame = backdrop.bounds
            backdrop.addSubview(clock)
            let backdropPanel = LockScreenPanel(frame: screen.frame, content: backdrop)
            backdropPanel.ignoresMouseEvents = true

            let player = LockScreenHostingView(rootView: LockScreenPlayerView(music: music, lyrics: lyrics, style: style))
            player.sizingOptions = []
            let playerPanel = LockScreenPanel(frame: Self.playerFrame(in: screen.frame), content: player)

            for panel in [backdropPanel, playerPanel] {
                panel.alphaValue = 0
                panel.orderFrontRegardless()
                space.add(panel)
            }
            playerPanel.alphaValue = 1
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.7
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                backdropPanel.animator().alphaValue = 1
            }
            backdrops.append(backdrop)
            panels += [backdropPanel, playerPanel]
        }
    }

    private func hide() {
        panels.forEach { $0.close() }
        panels = []
        backdrops = []
    }

    static func playerFrame(in screen: CGRect) -> CGRect {
        let width = min(screen.width * 0.8, 1200)
        return CGRect(x: screen.midX - width / 2,
                      y: screen.minY + screen.height * 0.28,
                      width: width,
                      height: screen.height * 0.535).integral
    }
}

private final class LockScreenPanel: NSPanel {
    init(frame: CGRect, content: NSView) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        contentView = content
        setFrame(frame, display: false)
        level = .screenSaver
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isMovable = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    }

    override var canBecomeKey: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

private final class LockScreenHostingView: NSHostingView<LockScreenPlayerView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}
