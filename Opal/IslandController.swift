import AppKit
import Combine
import SwiftUI

@MainActor
final class IslandController {
    let model: IslandModel
    let panel = IslandPanel()
    private let music: MusicModel
    private var hoverTask: Task<Void, Never>?
    private var shrinkTask: Task<Void, Never>?
    private var activityTask: Task<Void, Never>?
    private var screenObserver: NSObjectProtocol?
    private var trackSubscription: AnyCancellable?

    init?(music: MusicModel) {
        guard let metrics = IslandMetrics.current() else { return nil }
        self.music = music
        model = IslandModel(metrics: metrics)

        let hoverView = HoverView()
        hoverView.onHoverChange = { [weak self] in self?.trackPointer() }
        let hosting = IslandHostingView(rootView: IslandView(model: model, music: music))
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        hosting.frame = hoverView.bounds
        hoverView.addSubview(hosting)
        panel.contentView = hoverView
        panel.setFrame(model.windowFrame, display: true)
        panel.orderFrontRegardless()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensChanged() }
        }
        trackSubscription = music.$track.sink { [weak self] in self?.updateActivity(for: $0) }
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != model.isExpanded else { return }
        change { $0.isExpanded = expanded }
        if expanded {
            music.refresh()
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
        }
    }

    private func change(_ update: (IslandModel) -> Void) {
        let target = IslandModel(metrics: model.metrics)
        target.isExpanded = model.isExpanded
        target.showsActivity = model.showsActivity
        update(target)
        panel.setFrame(panel.frame.union(target.windowFrame), display: true)
        update(model)
        shrinkTask?.cancel()
        shrinkTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self else { return }
            self.panel.setFrame(self.model.windowFrame, display: true)
        }
    }

    private func updateActivity(for track: Track?) {
        activityTask?.cancel()
        activityTask = nil
        if track?.isPlaying == true {
            setActivity(true)
        } else if track == nil {
            setActivity(false)
        } else {
            activityTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                self?.setActivity(false)
            }
        }
    }

    private func setActivity(_ shows: Bool) {
        guard shows != model.showsActivity else { return }
        change { $0.showsActivity = shows }
    }

    private var pointerIsOverIsland: Bool {
        model.islandFrame.insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation)
    }

    private func trackPointer() {
        guard hoverTask == nil else { return }
        hoverTask = Task { [weak self] in
            while let self, self.model.isExpanded || self.panel.frame.insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation) {
                let target = self.pointerIsOverIsland
                try? await Task.sleep(for: .milliseconds(target ? 80 : 250))
                if self.pointerIsOverIsland == target {
                    self.setExpanded(target)
                }
            }
            self?.hoverTask = nil
        }
    }

    private func screensChanged() {
        guard let metrics = IslandMetrics.current(), metrics != model.metrics else { return }
        shrinkTask?.cancel()
        model.metrics = metrics
        panel.setFrame(model.windowFrame, display: true)
    }
}
