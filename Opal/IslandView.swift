import SwiftUI

struct IslandView: View {
    @ObservedObject var model: IslandModel
    let music: MusicModel
    let battery: BatteryModel
    let audio: AudioModel
    let calendar: CalendarModel
    let weather: WeatherModel
    let timer: TimerModel
    let meetings: MeetingModel
    let settings: AppSettings
    let headphones: HeadphonesModel
    let clipboard: ClipboardModel
    let lyrics: LyricsModel
    let updates: UpdateModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var size: CGSize {
        model.metrics.islandSize(for: model.state)
    }

    private var animation: Animation? {
        reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82)
    }

    private var shape: IslandShape {
        IslandShape(topRadius: model.state.isOpen ? 14 : IslandShape.collapsedTopRadius,
                    bottomRadius: model.state.isOpen ? 28 : 10)
    }

    var body: some View {
        shape
            .fill(.black)
            .overlay(alignment: .top) {
                if model.state.isExpanded {
                    ExpandedView(model: model, music: music, battery: battery, audio: audio, calendar: calendar, weather: weather, timer: timer, settings: settings, headphones: headphones, clipboard: clipboard, lyrics: lyrics)
                        .transition(.blurReplace)
                } else if let banner = model.state.banner {
                    bannerView(banner)
                        .transition(.blurReplace)
                } else if let notice = model.state.notice {
                    noticeView(notice)
                        .frame(width: size.width)
                        .transition(.opacity)
                } else if model.state.showsTimer {
                    TimerActivityView(timer: timer, music: music, showsMusic: model.state.showsMusic, height: model.metrics.notchSize.height)
                        .frame(width: size.width)
                        .transition(.opacity)
                } else if model.state.showsMusic {
                    MusicActivityView(music: music, height: model.metrics.notchSize.height)
                        .frame(width: size.width)
                        .transition(.opacity)
                }
            }
            .clipShape(shape)
            .overlay {
                IslandEdge(shape: shape, music: music, settings: settings)
                    .mask(LinearGradient(colors: [.clear, .black], startPoint: .center, endPoint: .bottom))
                    .opacity(model.state.isOpen ? 1 : 0)
            }
            .frame(width: size.width, height: size.height)
            .shadow(color: .black.opacity(model.state.isOpen ? 0.35 : 0), radius: 10, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(animation, value: model.state)
            .ignoresSafeArea()
            .environment(\.colorScheme, .dark)
    }

    @ViewBuilder private func bannerView(_ banner: IslandBanner) -> some View {
        switch banner {
        case .meeting(let event):
            MeetingReminderView(event: event, notchHeight: model.metrics.notchSize.height) {
                meetings.join(event)
                model.bannerClosed.send()
            } onDismiss: {
                meetings.silence(event)
                model.bannerClosed.send()
            }
            .id(event.id)
        case .headphones(let device):
            HeadphonesBannerView(device: device, headphones: headphones, notchHeight: model.metrics.notchSize.height)
                .id(device.uid)
        case .update:
            UpdateBannerView(updates: updates, notchHeight: model.metrics.notchSize.height) { model.bannerClosed.send() }
        case .weather(let alert):
            WeatherAlertView(alert: alert, notchHeight: model.metrics.notchSize.height) { model.bannerClosed.send() }
        }
    }

    @ViewBuilder private func noticeView(_ notice: IslandNotice) -> some View {
        switch notice {
        case .battery(let notice):
            BatteryNoticeView(notice: notice, height: model.metrics.notchSize.height)
        case .timer(let kind):
            TimerNoticeView(kind: kind, height: model.metrics.notchSize.height)
        }
    }
}

private struct IslandEdge: View {
    let shape: IslandShape
    @ObservedObject var music: MusicModel
    @ObservedObject var settings: AppSettings

    private var color: Color {
        guard settings.theme == .cover, music.track != nil, let cover = music.cover else { return .white.opacity(0.14) }
        return cover.accent.opacity(0.5)
    }

    var body: some View {
        shape.stroke(color, lineWidth: 1)
    }
}
