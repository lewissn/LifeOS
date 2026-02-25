import SwiftUI
import SwiftData

struct DataView: View {
    @Query(sort: \SleepSession.createdAt, order: .reverse) private var sleepSessions: [SleepSession]
    @Query(sort: \WakeState.date, order: .reverse) private var wakeStates: [WakeState]
    @Query(sort: \ThemeTag.frequency, order: .reverse) private var themes: [ThemeTag]

    @State private var showingWeeklySummary = false
    @State private var showingConstellation = false

    private let sleepEngine = SleepIntelligenceEngine()

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: LifeOS.Spacing.xl) {
                    header
                    sleepMetricsSection
                    LifeOS.HairlineDivider()
                    moodSection
                    LifeOS.HairlineDivider()
                    themesSection
                    LifeOS.HairlineDivider()
                    navigationSection
                    Spacer(minLength: LifeOS.Spacing.section)
                }
                .padding(.horizontal, LifeOS.Spacing.xl)
                .padding(.top, LifeOS.Spacing.xxl)
            }
        }
        .fullScreenCover(isPresented: $showingWeeklySummary) {
            WeeklySummaryView()
        }
        .fullScreenCover(isPresented: $showingConstellation) {
            ConstellationView()
        }
    }

    // MARK: - Header

    private var header: some View {
        Text("data")
            .font(LifeOS.Typography.largeTitle)
            .foregroundStyle(LifeOS.Colors.textPrimary)
    }

    // MARK: - Sleep Metrics

    private var sleepMetricsSection: some View {
        let metrics = sleepEngine.computeMetrics(from: sleepSessions)

        return VStack(alignment: .leading, spacing: LifeOS.Spacing.lg) {
            sectionLabel("sleep")

            HStack(spacing: LifeOS.Spacing.xl) {
                metricItem(
                    label: "last night",
                    value: metrics.map { formatHours($0.lastNightDuration) } ?? "—"
                )
                metricItem(
                    label: "baseline",
                    value: metrics.map { formatHours($0.baseline) } ?? "—"
                )
                metricItem(
                    label: "debt",
                    value: metrics.map { formatHours($0.sleepDebt) } ?? "—"
                )
            }

            HStack(spacing: LifeOS.Spacing.xl) {
                metricItem(
                    label: "fragmentation",
                    value: metrics.map { String(format: "%.1f", $0.fragmentationIndex) } ?? "—"
                )
                metricItem(
                    label: "stability",
                    value: metrics.map { String(format: "%.0f%%", $0.stabilityScore * 100) } ?? "—"
                )
                metricItem(
                    label: "trend",
                    value: metrics.map { trendLabel($0.trend) } ?? "—"
                )
            }
        }
    }

    // MARK: - Mood

    private var moodSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.lg) {
            sectionLabel("mood")

            let recentMoods = Array(wakeStates.prefix(7))

            if recentMoods.isEmpty {
                Text("no mood data yet")
                    .font(LifeOS.Typography.caption)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            } else {
                HStack(spacing: 3) {
                    ForEach(recentMoods.reversed(), id: \.id) { state in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(moodColor(state.moodScore))
                            .frame(maxWidth: .infinity, maxHeight: 32)
                            .frame(height: max(4, CGFloat(state.moodScore) * 32))
                    }
                }
                .frame(height: 32, alignment: .bottom)

                let avgMood = recentMoods.reduce(0.0) { $0 + $1.moodScore } / Double(recentMoods.count)
                let drift = recentMoods.count >= 2
                    ? (recentMoods.first!.moodScore - recentMoods.last!.moodScore)
                    : 0

                HStack(spacing: LifeOS.Spacing.xl) {
                    metricItem(label: "average", value: String(format: "%.0f%%", avgMood * 100))
                    metricItem(label: "drift", value: String(format: "%+.0f%%", drift * 100))
                }
            }
        }
    }

    // MARK: - Themes

    private var themesSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("themes")

            let topThemes = Array(themes.prefix(6))
            if topThemes.isEmpty {
                Text("no themes yet")
                    .font(LifeOS.Typography.caption)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            } else {
                ForEach(topThemes, id: \.id) { theme in
                    HStack {
                        Text(theme.name)
                            .font(LifeOS.Typography.body)
                            .foregroundStyle(LifeOS.Colors.textPrimary)
                        Spacer()
                        Text("×\(theme.frequency)")
                            .font(LifeOS.Typography.micro)
                            .foregroundStyle(LifeOS.Colors.textSecondary)
                    }
                }
            }
        }
    }

    // MARK: - Navigation

    private var navigationSection: some View {
        VStack(spacing: LifeOS.Spacing.md) {
            navButton("weekly summary") { showingWeeklySummary = true }
            navButton("constellation") { showingConstellation = true }
        }
    }

    private func navButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .font(LifeOS.Typography.body)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            }
            .padding(.vertical, LifeOS.Spacing.md)
        }
    }

    // MARK: - Components

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(LifeOS.Typography.micro)
            .foregroundStyle(LifeOS.Colors.textSecondary)
            .tracking(1.5)
    }

    private func metricItem(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.xs) {
            Text(value)
                .font(LifeOS.Typography.headline)
                .foregroundStyle(LifeOS.Colors.textPrimary)
            Text(label)
                .font(LifeOS.Typography.micro)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Helpers

    private func formatHours(_ hours: Double) -> String {
        let h = Int(hours)
        let m = Int((hours - Double(h)) * 60)
        return "\(h)h \(m)m"
    }

    private func trendLabel(_ trend: SleepIntelligenceEngine.SleepMetrics.Trend) -> String {
        switch trend {
        case .improving: return "improving"
        case .declining: return "declining"
        case .stable:    return "stable"
        }
    }

    private func moodColor(_ score: Double) -> Color {
        Color(
            red: lerp(0.45, 0.55, score),
            green: lerp(0.40, 0.70, score),
            blue: lerp(0.55, 0.55, score)
        )
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }
}
