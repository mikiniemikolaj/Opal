import Combine
import CoreGraphics

@MainActor
final class IslandModel: ObservableObject {
    @Published var isExpanded = false
    @Published var showsActivity = false
    @Published var metrics: IslandMetrics

    init(metrics: IslandMetrics) {
        self.metrics = metrics
    }

    var islandFrame: CGRect {
        isExpanded ? metrics.expandedFrame : metrics.collapsedFrame(showsActivity: showsActivity)
    }

    var windowFrame: CGRect {
        isExpanded ? metrics.expandedWindowFrame : islandFrame
    }
}
