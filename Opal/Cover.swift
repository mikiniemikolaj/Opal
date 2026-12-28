import AppKit
import SwiftUI

struct Cover {
    let image: NSImage
    let backdrop: NSImage
    let accent: Color

    private static let side = 32

    init?(data: Data) {
        guard let image = NSImage(data: data),
              let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let context = CGContext(data: nil,
                                      width: Self.side,
                                      height: Self.side,
                                      bitsPerComponent: 8,
                                      bytesPerRow: Self.side * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .medium
        context.draw(source, in: CGRect(x: 0, y: 0, width: Self.side, height: Self.side))
        guard let thumbnail = context.makeImage(), let pixels = context.data else { return nil }
        self.image = image
        backdrop = NSImage(cgImage: thumbnail, size: NSSize(width: Self.side, height: Self.side))
        accent = Self.accent(of: UnsafeBufferPointer(start: pixels.assumingMemoryBound(to: UInt8.self),
                                                     count: Self.side * Self.side * 4))
    }

    private static func accent(of pixels: UnsafeBufferPointer<UInt8>) -> Color {
        let bucketCount = 12
        var weights = [Double](repeating: 0, count: bucketCount)
        var sums = [SIMD3<Double>](repeating: .zero, count: bucketCount)
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let rgb = SIMD3(Double(pixels[offset]), Double(pixels[offset + 1]), Double(pixels[offset + 2])) / 255
            let (hue, saturation, brightness) = hsb(rgb)
            guard saturation > 0.25, brightness > 0.2 else { continue }
            let bucket = min(Int(hue * Double(bucketCount)), bucketCount - 1)
            let weight = saturation * brightness
            weights[bucket] += weight
            sums[bucket] += rgb * weight
        }
        guard let best = weights.indices.max(by: { weights[$0] < weights[$1] }),
              weights[best] > Double(side * side) * 0.02 else { return .white }
        let (hue, saturation, brightness) = hsb(sums[best] / weights[best])
        return Color(hue: hue, saturation: min(saturation, 0.6), brightness: max(brightness, 0.92))
    }

    private static func hsb(_ rgb: SIMD3<Double>) -> (Double, Double, Double) {
        let highest = rgb.max()
        let range = highest - rgb.min()
        guard range > 0 else { return (0, 0, highest) }
        let sector: Double
        if highest == rgb.x {
            sector = (rgb.y - rgb.z) / range
        } else if highest == rgb.y {
            sector = (rgb.z - rgb.x) / range + 2
        } else {
            sector = (rgb.x - rgb.y) / range + 4
        }
        let hue = sector / 6
        return (hue < 0 ? hue + 1 : hue, range / highest, highest)
    }
}

struct CoverBackdrop: View {
    let cover: Cover?

    var body: some View {
        ZStack {
            if let cover {
                Image(nsImage: cover.backdrop)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .blur(radius: 30, opaque: true)
                    .saturation(1.4)
                    .opacity(0.42)
                    .id(ObjectIdentifier(cover.image))
                    .transition(.opacity)
            }
        }
        .frame(width: IslandMetrics.expandedSize.width, height: IslandMetrics.expandedSize.height)
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .clear, location: 0.12), .init(color: .black, location: 0.85)],
                             startPoint: .top, endPoint: .bottom))
        .animation(.easeInOut(duration: 0.5), value: cover.map { ObjectIdentifier($0.image) })
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
