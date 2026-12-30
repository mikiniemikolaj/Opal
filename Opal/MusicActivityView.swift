import SwiftUI

struct MusicActivityView: View {
    @ObservedObject var music: MusicModel
    let height: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ArtworkView(image: music.cover?.icon, cornerRadius: 6, symbolSize: 11)
                .frame(width: height - 10, height: height - 10)
                .frame(width: IslandMetrics.activityWidth)
            Spacer(minLength: 0)
            EqualizerView(isPlaying: music.track?.isPlaying ?? false, tint: music.cover?.accent ?? .white)
                .frame(width: 18, height: 14)
                .frame(width: IslandMetrics.activityWidth)
        }
        .padding(.horizontal, IslandShape.collapsedTopRadius)
        .frame(height: height)
    }
}

struct EqualizerView: NSViewRepresentable {
    let isPlaying: Bool
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeNSView(context: Context) -> EqualizerNSView {
        EqualizerNSView()
    }

    func updateNSView(_ view: EqualizerNSView, context: Context) {
        view.isAnimating = isPlaying && !reduceMotion
        view.tint = NSColor(tint)
    }
}

final class EqualizerNSView: NSView {
    private static let patterns: [[CGFloat]] = [
        [0.35, 0.9, 0.5, 0.75, 0.35],
        [0.8, 0.4, 1.0, 0.55, 0.8],
        [0.5, 1.0, 0.35, 0.85, 0.5],
        [0.7, 0.45, 0.8, 0.3, 0.7]
    ]
    private static let durations: [CFTimeInterval] = [1.1, 0.9, 1.25, 1.0]
    private let bars = patterns.map { _ in CALayer() }

    var isAnimating = false {
        didSet {
            if isAnimating != oldValue { updateAnimations() }
        }
    }

    var tint = NSColor.white {
        didSet {
            if tint != oldValue { bars.forEach { $0.backgroundColor = tint.cgColor } }
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for bar in bars {
            bar.backgroundColor = NSColor.white.cgColor
            bar.cornerRadius = 1.5
            layer?.addSublayer(bar)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let width: CGFloat = 3
        let gap = (bounds.width - width * CGFloat(bars.count)) / CGFloat(bars.count - 1)
        for (index, bar) in bars.enumerated() {
            bar.bounds = CGRect(x: 0, y: 0, width: width, height: restingHeight)
            bar.position = CGPoint(x: width / 2 + CGFloat(index) * (width + gap), y: bounds.midY)
        }
        CATransaction.commit()
        updateAnimations()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAnimations()
    }

    private var restingHeight: CGFloat {
        bounds.height * 0.3
    }

    private func updateAnimations() {
        for (index, bar) in bars.enumerated() {
            guard isAnimating, window != nil, bounds.height > 0 else {
                bar.removeAllAnimations()
                continue
            }
            let animation = CAKeyframeAnimation(keyPath: "bounds.size.height")
            animation.values = Self.patterns[index].map { $0 * bounds.height }
            animation.duration = Self.durations[index]
            animation.calculationMode = .cubic
            animation.repeatCount = .infinity
            animation.isRemovedOnCompletion = false
            animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
            bar.add(animation, forKey: "level")
        }
    }
}
