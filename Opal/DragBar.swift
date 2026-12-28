import SwiftUI

struct DragBar: View {
    let fraction: Double
    var height: CGFloat = 5
    var tint = Color.white
    var onDrag: (Double) -> Void
    var onEnd: (Double) -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(.white.opacity(0.2))
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(tint)
                        .frame(width: geometry.size.width * min(max(fraction, 0), 1))
                }
                .clipShape(Capsule())
                .frame(height: height)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { onDrag(Self.fraction($0.location.x, in: geometry.size.width)) }
                        .onEnded { onEnd(Self.fraction($0.location.x, in: geometry.size.width)) },
                    including: isEnabled ? .all : .none
                )
        }
        .frame(height: max(height, 16))
    }

    private static func fraction(_ x: CGFloat, in width: CGFloat) -> Double {
        width > 0 ? min(max(x / width, 0), 1) : 0
    }
}
