import Combine
import CoreGraphics

struct IslandState: Equatable {
    var isExpanded = false
    var showsMusic = false
    var notice: BatteryNotice?

    var sideWidth: CGFloat {
        if notice != nil { return IslandMetrics.noticeWidth }
        return showsMusic ? IslandMetrics.activityWidth : 0
    }
}

@MainActor
final class IslandModel: ObservableObject {
    @Published var state = IslandState()
    @Published var tab = IslandTab.home
    @Published var isEditing = false
    @Published var metrics: IslandMetrics

    init(metrics: IslandMetrics) {
        self.metrics = metrics
    }
}
