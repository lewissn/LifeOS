import SwiftUI

struct MoodSlider: View {
    @Binding var value: Double
    var onCommit: (() -> Void)?

    @State private var isDragging = false

    private let trackHeight: CGFloat = 2
    private let thumbSize: CGFloat = 18

    var body: some View {
        VStack(spacing: LifeOS.Spacing.lg) {
            Text("how do you feel?")
                .font(LifeOS.Typography.caption)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(1.2)

            GeometryReader { geometry in
                let width = geometry.size.width
                let thumbX = value * width

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(LifeOS.Colors.divider)
                        .frame(height: trackHeight)

                    Capsule()
                        .fill(interpolatedColor)
                        .frame(width: max(0, thumbX), height: trackHeight)

                    Circle()
                        .fill(interpolatedColor)
                        .frame(width: thumbSize, height: thumbSize)
                        .shadow(color: interpolatedColor.opacity(0.3), radius: isDragging ? 8 : 0)
                        .offset(x: thumbX - thumbSize / 2)
                        .scaleEffect(isDragging ? 1.15 : 1.0)
                        .animation(LifeOS.Motion.quick, value: isDragging)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            isDragging = true
                            let newValue = gesture.location.x / width
                            value = min(max(newValue, 0), 1)
                        }
                        .onEnded { _ in
                            isDragging = false
                            onCommit?()
                        }
                )
            }
            .frame(height: thumbSize)
        }
    }

    private var interpolatedColor: Color {
        Color(
            red: lerp(0.45, 0.55, value),
            green: lerp(0.40, 0.70, value),
            blue: lerp(0.55, 0.55, value)
        )
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }
}
