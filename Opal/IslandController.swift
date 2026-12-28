import AppKit
import SwiftUI

@MainActor
final class IslandController {
    let model: IslandModel
    let panel = IslandPanel()
    private let music: MusicModel
    private var hoverTask: Task<Void, Never>?
    private var shrinkTask: Task<Void, Never>?
    private var screenObserver: NSObjectProtocol?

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
        panel.setFrame(metrics.collapsedFrame, display: true)
        panel.orderFrontRegardless()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensChanged() }
        }
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != model.isExpanded else { return }
        shrinkTask?.cancel()
        if expanded {
            panel.setFrame(model.metrics.expandedWindowFrame, display: true)
            model.isExpanded = true
            music.refresh()
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
        } else {
            model.isExpanded = false
            shrinkTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled, let self else { return }
                self.panel.setFrame(self.model.metrics.collapsedFrame, display: true)
            }
        }
    }

    private var pointerIsOverIsland: Bool {
        let frame = model.isExpanded ? model.metrics.expandedFrame : model.metrics.collapsedFrame
        return frame.insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation)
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
        panel.setFrame(model.isExpanded ? metrics.expandedWindowFrame : metrics.collapsedFrame, display: true)
    }
}
