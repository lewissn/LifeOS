import SwiftUI

struct ContentView: View {
    @State private var currentPage = 1
    @State private var showingAlarm = false

    var body: some View {
        ZStack(alignment: .top) {
            LifeOS.Colors.background
                .ignoresSafeArea()

            TabView(selection: $currentPage) {
                DreamEntryView()
                    .tag(0)

                MorningView()
                    .tag(1)

                DataView()
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()

            topBar
        }
    }

    private var topBar: some View {
        HStack {
            pageIndicator

            Spacer()

            Button { showingAlarm = true } label: {
                Image(systemName: "sunrise")
                    .font(.system(size: 12, weight: .light))
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .frame(width: 32, height: 32)
            }
            .fullScreenCover(isPresented: $showingAlarm) {
                AlarmSettingsWrapper()
            }
        }
        .padding(.horizontal, LifeOS.Spacing.xl)
        .padding(.top, LifeOS.Spacing.xs)
    }

    private var pageIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(index == currentPage ? LifeOS.Colors.textSecondary : LifeOS.Colors.divider)
                    .frame(width: 4, height: 4)
                    .animation(LifeOS.Motion.quick, value: currentPage)
            }
        }
    }
}

private struct AlarmSettingsWrapper: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AlarmView()

            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(LifeOS.Colors.textSecondary)
                            .frame(width: 32, height: 32)
                    }
                }
                .padding(.horizontal, LifeOS.Spacing.md)
                .padding(.top, LifeOS.Spacing.sm)
                Spacer()
            }
        }
    }
}
