import Accelerate
import AppKit
import SwiftUI

struct Cover: @unchecked Sendable {
    let image: NSImage
    let icon: NSImage
    let thumbnail: CGImage
    let backdrop: NSImage
    let accent: Color
    let vividOpacity: Double

    private static let side = 32
    private static let largestSide = 640
    private static let iconSide = 72

    static func load(_ data: Data) async -> Cover? {
        await Task.detached(priority: .userInitiated) { Cover(data: data) }.value
    }

    init?(data: Data) {
        guard let file = CGImageSourceCreateWithData(data as CFData, nil),
              let source = Self.scaled(file, to: Self.largestSide),
              let icon = Self.icon(of: source),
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
        image = NSImage(cgImage: source, size: .zero)
        self.icon = NSImage(cgImage: icon, size: .zero)
        self.thumbnail = thumbnail
        backdrop = NSImage(cgImage: Self.blurred(thumbnail) ?? thumbnail, size: .zero)
        let bytes = UnsafeBufferPointer(start: pixels.assumingMemoryBound(to: UInt8.self), count: Self.side * Self.side * 4)
        accent = Self.accent(of: bytes)
        vividOpacity = min(0.9, 0.34 / max(Self.brightestArea(of: bytes), 0.01))
    }

    private static func scaled(_ file: CGImageSource, to side: Int) -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(file, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                      kCGImageSourceCreateThumbnailWithTransform: true,
                                                      kCGImageSourceShouldCacheImmediately: true,
                                                      kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary)
    }

    private static func icon(of source: CGImage) -> CGImage? {
        let scale = CGFloat(iconSide) / CGFloat(max(source.width, source.height))
        let size = CGSize(width: (CGFloat(source.width) * scale).rounded(), height: (CGFloat(source.height) * scale).rounded())
        guard let context = CGContext(data: nil,
                                      width: max(Int(size.width), 1),
                                      height: max(Int(size.height), 1),
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(source, in: CGRect(origin: .zero, size: size))
        return context.makeImage()
    }

    private static func blurred(_ thumbnail: CGImage) -> CGImage? {
        let side = Self.side * 4
        guard let context = CGContext(data: nil,
                                      width: side,
                                      height: side,
                                      bitsPerComponent: 8,
                                      bytesPerRow: side * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(thumbnail, in: CGRect(x: 0, y: 0, width: side, height: side))
        guard let data = context.data else { return nil }
        var pixels = vImage_Buffer(data: data, height: vImagePixelCount(side), width: vImagePixelCount(side), rowBytes: side * 4)
        let copy = UnsafeMutableRawPointer.allocate(byteCount: side * side * 4, alignment: 16)
        defer { copy.deallocate() }
        var other = vImage_Buffer(data: copy, height: pixels.height, width: pixels.width, rowBytes: side * 4)
        let sigma = 30 * Double(side) / 520
        let box = UInt32((12 * sigma * sigma / 4 + 1).squareRoot()) | 1
        for _ in 0..<2 {
            vImageBoxConvolve_ARGB8888(&pixels, &other, nil, 0, 0, box, box, nil, vImage_Flags(kvImageEdgeExtend))
            vImageBoxConvolve_ARGB8888(&other, &pixels, nil, 0, 0, box, box, nil, vImage_Flags(kvImageEdgeExtend))
        }
        saturate(&pixels, by: 1.4)
        return context.makeImage()
    }

    private static func saturate(_ pixels: inout vImage_Buffer, by amount: Double) {
        let divisor = 256.0
        let gray = [0.213, 0.715, 0.072].map { $0 * (1 - amount) }
        var matrix = [Int16](repeating: 0, count: 16)
        for source in 0..<3 {
            for target in 0..<3 {
                matrix[source * 4 + target] = Int16(((gray[source] + (source == target ? amount : 0)) * divisor).rounded())
            }
        }
        matrix[15] = Int16(divisor)
        var target = pixels
        vImageMatrixMultiply_ARGB8888(&pixels, &target, matrix, Int32(divisor), nil, nil, vImage_Flags(kvImageNoFlags))
    }

    private static func brightestArea(of pixels: UnsafeBufferPointer<UInt8>) -> Double {
        let block = 4
        let columns = side / block
        var sums = [Double](repeating: 0, count: columns * columns)
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let pixel = offset / 4
            let luma = 0.213 * Double(pixels[offset]) + 0.715 * Double(pixels[offset + 1]) + 0.072 * Double(pixels[offset + 2])
            sums[pixel / side / block * columns + pixel % side / block] += luma / 255
        }
        return (sums.max() ?? 0) / Double(block * block)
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
    var isVivid = false

    var body: some View {
        ZStack {
            if let cover {
                Image(nsImage: cover.backdrop)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .opacity(isVivid ? cover.vividOpacity : 0.42)
                    .id(ObjectIdentifier(cover.image))
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .clear, location: isVivid ? 0.06 : 0.12), .init(color: .black, location: isVivid ? 0.55 : 0.85)],
                             startPoint: .top, endPoint: .bottom))
        .animation(.easeInOut(duration: 0.5), value: cover.map { ObjectIdentifier($0.image) })
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
