import AppKit
import SwiftUI

struct ThemeColor: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    static let defaults = [ThemeColor(red: 0.07, green: 0.72, blue: 0.53),
                           ThemeColor(red: 0.3, green: 0.43, blue: 0.96),
                           ThemeColor(red: 0.94, green: 0.4, blue: 0.58)]
    private static let brightestLuma = 0.5

    init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
    }

    init?(_ color: Color) {
        guard let color = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        self.init(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent)
    }

    init?(hex: String) {
        guard hex.count == 6, hex.allSatisfy(\.isHexDigit), let value = Int(hex, radix: 16) else { return nil }
        self.init(red: Double(value >> 16) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }

    var hex: String {
        [red, green, blue].map { String(format: "%02x", Int(($0 * 255).rounded())) }.joined()
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue)
    }

    var backdrop: Color {
        let luma = 0.213 * red + 0.715 * green + 0.072 * blue
        let scale = luma > Self.brightestLuma ? Self.brightestLuma / luma : 1
        return Color(.sRGB, red: red * scale, green: green * scale, blue: blue * scale)
    }
}
