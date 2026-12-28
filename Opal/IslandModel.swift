import Combine
import CoreGraphics

@MainActor
final class IslandModel: ObservableObject {
    @Published var isExpanded = false
    @Published var metrics: IslandMetrics

    init(metrics: IslandMetrics) {
        self.metrics = metrics
    }
}
