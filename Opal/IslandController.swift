import AppKit
import Combine
import SwiftUI

@MainActor
final class IslandController {
    let model: IslandModel
    let panel = IslandPanel()
    private let music: MusicModel
    private let calendar: CalendarModel
    private let weather: WeatherModel
    private let meetings: MeetingModel
    private let settings: AppSettings
    private let headphones: HeadphonesModel
    private let updates: UpdateModel
    private var hoverTask: Task<Void, Never>?
    private var shrinkTask: Task<Void, Never>?
    private var activityTask: Task<Void, Never>?
    private var screenObserver: NSObjectProtocol?
    private var noticeTask: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?
    private var isHidden = false
    private var hasWaitingUpdate = false
    private var waitingAlert: WeatherAlert?
    private var subscriptions = Set<AnyCancellable>()

    init?(music: MusicModel, battery: BatteryModel, audio: AudioModel, calendar: CalendarModel, weather: WeatherModel, timer: TimerModel, meetings: MeetingModel, settings: AppSettings, headphones: HeadphonesModel, clipboard: ClipboardModel, lyrics: LyricsModel, fullScreen: FullScreenMonitor, updates: UpdateModel, alerts: WeatherAlertModel) {
        guard let metrics = IslandMetrics.current() else { return nil }
        self.music = music
        self.calendar = calendar
        self.weather = weather
        self.meetings = meetings
        self.settings = settings
        self.headphones = headphones
        self.updates = updates
        model = IslandModel(metrics: metrics)

        let hoverView = HoverView()
        hoverView.onHoverChange = { [weak self] in self?.trackPointer() }
        let hosting = IslandHostingView(rootView: IslandView(model: model, music: music, battery: battery, audio: audio, calendar: calendar, weather: weather, timer: timer, meetings: meetings, settings: settings, headphones: headphones, clipboard: clipboard, lyrics: lyrics, updates: updates))
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        hosting.frame = hoverView.bounds
        hoverView.addSubview(hosting)
        panel.contentView = hoverView
        panel.setFrame(metrics.windowFrame(for: model.state), display: true)
        panel.orderFrontRegardless()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensChanged() }
        }
        music.$track
            .combineLatest(settings.$showsMusicActivity)
            .sink { [weak self] track, isOn in self?.updateActivity(for: isOn ? track : nil) }
            .store(in: &subscriptions)
        model.$isEditing
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] in self?.setTyping($0) }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification, object: panel)
            .sink { [weak self] _ in self?.model.isEditing = false }
            .store(in: &subscriptions)
        battery.notices
            .filter { _ in settings.showsBatteryNotices }
            .sink { [weak self] in self?.show(.battery($0), for: .seconds(3)) }
            .store(in: &subscriptions)
        meetings.reminders
            .filter { _ in settings.showsMeetingReminders }
            .sink { [weak self] in self?.present(.meeting($0), for: .seconds(20)) }
            .store(in: &subscriptions)
        headphones.arrivals
            .filter { _ in settings.showsHeadphones }
            .sink { [weak self] in self?.present(.headphones($0), for: .seconds(5)) }
            .store(in: &subscriptions)
        updates.announcements
            .sink { [weak self] in self?.presentUpdate() }
            .store(in: &subscriptions)
        alerts.alerts
            .sink { [weak self] in self?.presentAlert($0) }
            .store(in: &subscriptions)
        settings.$showsWeatherAlerts
            .filter { !$0 }
            .sink { [weak self] _ in self?.waitingAlert = nil }
            .store(in: &subscriptions)
        fullScreen.$isFullScreen
            .combineLatest(settings.$hidesInFullScreen)
            .sink { [weak self] isFullScreen, hides in self?.setHidden(isFullScreen && hides) }
            .store(in: &subscriptions)
        model.bannerClosed
            .sink { [weak self] in self?.closeBanner() }
            .store(in: &subscriptions)
        timer.finished
            .filter { _ in settings.showsTimerNotices }
            .sink { [weak self] in self?.show(.timer($0), for: .seconds(6)) }
            .store(in: &subscriptions)
        timer.$session
            .map { $0 != nil }
            .removeDuplicates()
            .sink { [weak self] shows in self?.change { $0.showsTimer = shows } }
            .store(in: &subscriptions)
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != model.state.isExpanded, !(expanded && isHidden) else { return }
        change { $0.isExpanded = expanded }
        if expanded {
            music.refresh()
            calendar.refresh()
            weather.refreshIfNeeded()
            headphones.refresh()
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
        }
    }

    private func setHidden(_ hidden: Bool) {
        guard hidden != isHidden else { return }
        isHidden = hidden
        if hidden {
            model.isEditing = false
            setExpanded(false)
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
            presentWaiting()
        }
    }

    private func change(_ update: (inout IslandState) -> Void) {
        var state = model.state
        update(&state)
        guard state != model.state else { return }
        panel.setFrame(panel.frame.union(model.metrics.windowFrame(for: state)), display: true)
        model.state = state
        shrinkTask?.cancel()
        shrinkTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self else { return }
            self.panel.setFrame(self.model.metrics.windowFrame(for: self.model.state), display: true)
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
        change { $0.showsMusic = shows }
    }

    private func show(_ notice: IslandNotice, for duration: Duration) {
        change { $0.notice = notice }
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.change { $0.notice = nil }
        }
    }

    private func present(_ banner: IslandBanner, for duration: Duration) {
        if case .meeting = model.state.banner, case .headphones = banner { return }
        change { $0.banner = banner }
        bannerTask?.cancel()
        bannerTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            while let self, !Task.isCancelled, !self.model.state.isExpanded, self.pointerIsOverIsland || self.isUpdating {
                try? await Task.sleep(for: .milliseconds(500))
            }
            guard !Task.isCancelled else { return }
            self?.closeBanner()
        }
    }

    private func closeBanner() {
        bannerTask?.cancel()
        change { $0.banner = nil }
        presentWaiting()
    }

    private func presentWaiting() {
        guard !isHidden else { return }
        if hasWaitingUpdate {
            presentUpdate()
        } else if let waitingAlert {
            presentAlert(waitingAlert)
        }
    }

    private func presentAlert(_ alert: WeatherAlert) {
        waitingAlert = nil
        guard alert.start > Date() else { return }
        guard !isHidden, !model.state.isOpen else {
            waitingAlert = alert
            return
        }
        present(.weather(alert), for: .seconds(12))
    }

    private var isUpdating: Bool {
        model.state.banner == .update && updates.isBusy
    }

    private func presentUpdate() {
        hasWaitingUpdate = isHidden || (model.state.banner != nil && model.state.banner != .update)
        guard !hasWaitingUpdate else { return }
        setExpanded(false)
        present(.update, for: .seconds(20))
    }

    private func setTyping(_ isTyping: Bool) {
        guard panel.acceptsTyping != isTyping else { return }
        panel.acceptsTyping = isTyping
        if isTyping {
            panel.makeKey()
        } else if panel.isKeyWindow {
            panel.orderOut(nil)
            if !isHidden { panel.orderFrontRegardless() }
        }
    }

    private var shouldStayExpanded: Bool {
        model.isEditing || (pointerIsOverIsland && (model.state.isExpanded || model.state.banner == nil))
    }

    private var pointerIsOverIsland: Bool {
        model.metrics.islandFrame(for: model.state).insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation)
    }

    private func trackPointer() {
        guard hoverTask == nil else { return }
        hoverTask = Task { [weak self] in
            while let self, self.model.state.isExpanded || self.panel.frame.insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation) {
                let target = self.shouldStayExpanded
                try? await Task.sleep(for: .milliseconds(target ? (self.model.state.isExpanded ? 150 : 50) : 180))
                if self.shouldStayExpanded == target {
                    self.setExpanded(target)
                    if !target { self.presentWaiting() }
                }
            }
            self?.hoverTask = nil
        }
    }

    private func screensChanged() {
        guard let metrics = IslandMetrics.current(), metrics != model.metrics else { return }
        shrinkTask?.cancel()
        model.metrics = metrics
        panel.setFrame(metrics.windowFrame(for: model.state), display: true)
    }
}
