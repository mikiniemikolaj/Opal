import Combine
import CoreGraphics

enum IslandNotice: Equatable {
    case battery(BatteryNotice)
    case timer(TimerKind)
}

struct IslandState: Equatable {
    var isExpanded = false
    var showsMusic = false
    var showsTimer = false
    var notice: IslandNotice?
    var reminder: CalendarEvent?

    var isOpen: Bool {
        isExpanded || reminder != nil
    }

    var sideWidth: CGFloat {
        if notice != nil { return IslandMetrics.noticeWidth }
        if showsTimer { return IslandMetrics.timerWidth }
        return showsMusic ? IslandMetrics.activityWidth : 0
    }
}

@MainActor
final class IslandModel: ObservableObject {
    @Published var state = IslandState()
    @Published var tab = IslandTab.home
    @Published var isEditing = false
    @Published var metrics: IslandMetrics
    let reminderClosed = PassthroughSubject<Void, Never>()

    init(metrics: IslandMetrics) {
        self.metrics = metrics
    }
}
