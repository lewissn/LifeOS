import SwiftUI

struct StateIndicator: View {
    let state: MorningState
    var showLabel: Bool = false

    @State private var glowing = false

    var body: some View {
        HStack(spacing: LifeOS.Spacing.sm) {
            Circle()
                .fill(state.indicatorColor)
                .frame(width: 6, height: 6)
                .opacity(glowing ? 0.9 : 0.5)
                .animation(LifeOS.Motion.breathe, value: glowing)

            if showLabel {
                Text(state.label.lowercased())
                    .font(LifeOS.Typography.micro)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .tracking(1.5)
            }
        }
        .onAppear { glowing = true }
    }
}
