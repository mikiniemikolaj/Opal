import SwiftUI

struct VinylView: View {
    let image: NSImage?
    let isPlaying: Bool
    let side: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(white: 0.055))
            Canvas { context, size in
                for step in 0..<22 {
                    let inset = size.width * (0.018 + CGFloat(step) * 0.0108)
                    context.stroke(Path(ellipseIn: CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)),
                                   with: .color(.white.opacity(step % 7 == 6 ? 0.14 : 0.05)),
                                   lineWidth: 0.8)
                }
            }
            Circle()
                .fill(AngularGradient(stops: [.init(color: .clear, location: 0.05),
                                              .init(color: .white.opacity(0.16), location: 0.12),
                                              .init(color: .clear, location: 0.2),
                                              .init(color: .clear, location: 0.55),
                                              .init(color: .white.opacity(0.16), location: 0.62),
                                              .init(color: .clear, location: 0.7)],
                                      center: .center))
            SpinningCover(image: image, isSpinning: isPlaying)
                .frame(width: side * 0.5, height: side * 0.5)
            Circle()
                .fill(Color(white: 0.055))
                .frame(width: side * 0.035, height: side * 0.035)
            Circle()
                .stroke(.white.opacity(0.12), lineWidth: 1)
        }
        .frame(width: side, height: side)
        .shadow(color: .black.opacity(0.45), radius: 20, y: 10)
        .overlay {
            Tonearm()
                .rotationEffect(.degrees(isPlaying ? 0 : -24), anchor: Tonearm.pivot)
                .animation(.spring(response: 0.9, dampingFraction: 0.8), value: isPlaying)
        }
        .accessibilityHidden(true)
    }
}

private struct Tonearm: View {
    static let pivot = UnitPoint(x: 1.03, y: 0.08)

    var body: some View {
        GeometryReader { geometry in
            let side = geometry.size.width
            let pivot = CGPoint(x: side * Self.pivot.x, y: side * Self.pivot.y)
            let bend = CGPoint(x: side * 0.98, y: side * 0.56)
            let tip = CGPoint(x: side * 0.85, y: side * 0.71)
            Path { path in
                path.move(to: pivot)
                path.addLine(to: bend)
                path.addLine(to: tip)
            }
            .stroke(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.7)], startPoint: .top, endPoint: .bottom),
                    style: StrokeStyle(lineWidth: side * 0.018, lineCap: .round, lineJoin: .round))
            RoundedRectangle(cornerRadius: side * 0.01)
                .fill(Color(white: 0.92))
                .frame(width: side * 0.045, height: side * 0.085)
                .rotationEffect(.degrees(41))
                .position(tip)
            Circle()
                .fill(Color(white: 0.85).gradient)
                .frame(width: side * 0.09, height: side * 0.09)
                .position(pivot)
        }
        .shadow(color: .black.opacity(0.35), radius: 5, x: 2, y: 4)
    }
}

private struct SpinningCover: NSViewRepresentable {
    let image: NSImage?
    let isSpinning: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeNSView(context: Context) -> SpinningCoverView {
        SpinningCoverView()
    }

    func updateNSView(_ view: SpinningCoverView, context: Context) {
        view.image = image
        view.isSpinning = isSpinning && !reduceMotion
    }
}

final class SpinningCoverView: NSView {
    private let spindle = CALayer()
    private let label = CALayer()

    var image: NSImage? {
        didSet {
            guard image !== oldValue else { return }
            if oldValue != nil, spindle.speed > 0 {
                let transition = CATransition()
                transition.type = .fade
                transition.duration = 1.2
                label.add(transition, forKey: "cover")
            }
            withoutActions { label.contents = image?.cgImage(forProposedRect: nil, context: nil, hints: nil) }
        }
    }

    var isSpinning = false {
        didSet {
            if isSpinning != oldValue { updateSpinning() }
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        label.backgroundColor = NSColor(white: 0.25, alpha: 1).cgColor
        label.contentsGravity = .resizeAspectFill
        label.masksToBounds = true
        spindle.addSublayer(label)
        layer?.addSublayer(spindle)
        spindle.speed = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        withoutActions {
            spindle.bounds = CGRect(origin: .zero, size: bounds.size)
            spindle.position = CGPoint(x: bounds.midX, y: bounds.midY)
            label.frame = spindle.bounds
            label.cornerRadius = bounds.width / 2
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, spindle.animation(forKey: "rotation") == nil else { return }
        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.fromValue = 0
        animation.toValue = -2 * Double.pi
        animation.duration = 8
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        spindle.add(animation, forKey: "rotation")
    }

    private func updateSpinning() {
        if isSpinning {
            let pausedTime = spindle.timeOffset
            spindle.speed = 1
            spindle.timeOffset = 0
            spindle.beginTime = 0
            spindle.beginTime = spindle.convertTime(CACurrentMediaTime(), from: nil) - pausedTime
        } else {
            let pausedTime = spindle.convertTime(CACurrentMediaTime(), from: nil)
            spindle.speed = 0
            spindle.timeOffset = pausedTime
        }
    }

    private func withoutActions(_ changes: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        changes()
        CATransaction.commit()
    }
}
