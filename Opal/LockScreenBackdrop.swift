import AppKit
import CoreImage

final class LockScreenBackdropView: NSView {
    private let content = CALayer()
    private let base = CALayer()
    private let drift = CALayer()
    private let shade = CALayer()
    private let passwordOpening = CAGradientLayer()
    private var coverTask: Task<Void, Never>?

    var cover: Cover? {
        didSet {
            guard cover?.image !== oldValue?.image else { return }
            showCover()
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        content.backgroundColor = NSColor(white: 0.1, alpha: 1).cgColor
        content.masksToBounds = true
        drift.opacity = 0.55
        shade.backgroundColor = NSColor(white: 0, alpha: 0.32).cgColor
        for item in [base, drift] {
            item.contentsGravity = .resizeAspectFill
            content.addSublayer(item)
        }
        content.addSublayer(shade)
        passwordOpening.type = .radial
        passwordOpening.colors = [0.38, 0.38, 0.55, 0.85, 1].map { NSColor.black.withAlphaComponent($0).cgColor }
        passwordOpening.locations = [0, 0.45, 0.65, 0.85, 1]
        passwordOpening.startPoint = CGPoint(x: 0.5, y: 0.11)
        passwordOpening.endPoint = CGPoint(x: 0.76, y: 0.37)
        content.mask = passwordOpening
        layer?.addSublayer(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        content.frame = bounds
        passwordOpening.frame = bounds
        shade.frame = bounds
        let side = hypot(bounds.width, bounds.height) * 1.15
        base.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        base.position = CGPoint(x: bounds.midX, y: bounds.midY)
        drift.bounds = CGRect(x: 0, y: 0, width: side * 1.4, height: side * 1.4)
        drift.position = CGPoint(x: bounds.width * 0.7, y: bounds.height * 0.75)
        CATransaction.commit()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        rotate(base, duration: 90, clockwise: true)
        rotate(drift, duration: 60, clockwise: false)
    }

    private func rotate(_ item: CALayer, duration: CFTimeInterval, clockwise: Bool) {
        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.fromValue = 0
        animation.toValue = clockwise ? -2 * Double.pi : 2 * Double.pi
        animation.duration = duration
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
        item.add(animation, forKey: "rotation")
    }

    private func showCover() {
        let source = cover?.backdrop.cgImage(forProposedRect: nil, context: nil, hints: nil)
        coverTask?.cancel()
        coverTask = Task { [weak self] in
            let image = await Task.detached(priority: .userInitiated) { source.flatMap(Self.blurred) }.value
            guard !Task.isCancelled else { return }
            self?.fade(to: image)
        }
    }

    private func fade(to image: CGImage?) {
        for item in [base, drift] {
            let transition = CATransition()
            transition.type = .fade
            transition.duration = item.contents == nil ? 0.4 : 1.6
            transition.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            item.add(transition, forKey: "cover")
            item.contents = image
        }
    }

    nonisolated private static let renderer = CIContext()

    nonisolated private static func blurred(_ source: CGImage) -> CGImage? {
        let scaled = CIImage(cgImage: source).transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let result = scaled
            .clampedToExtent()
            .applyingGaussianBlur(sigma: 26)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.5, kCIInputBrightnessKey: -0.06])
            .cropped(to: scaled.extent)
        return renderer.createCGImage(result, from: scaled.extent)
    }
}
