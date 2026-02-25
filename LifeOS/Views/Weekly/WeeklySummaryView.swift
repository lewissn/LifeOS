import SwiftUI
import SwiftData

struct WeeklySummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \SleepSession.createdAt, order: .reverse) private var sleepSessions: [SleepSession]
    @Query(sort: \WakeState.date, order: .reverse) private var wakeStates: [WakeState]
    @Query(sort: \ThemeTag.frequency, order: .reverse) private var themes: [ThemeTag]

    @State private var aiSummary: String?
    @State private var isGenerating = false

    private let sleepEngine = SleepIntelligenceEngine()
    private let aiEngine = AIExpressionEngine()

    private var weekSessions: [SleepSession] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        return sleepSessions.filter { $0.createdAt > weekAgo }
    }

    private var weekMoods: [WakeState] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        return wakeStates.filter { $0.date > weekAgo }
    }

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                closeBar

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: LifeOS.Spacing.xl) {
                        header
                        sleepSection
                        LifeOS.HairlineDivider()
                        moodDriftSection
                        LifeOS.HairlineDivider()
                        topThemesSection
                        LifeOS.HairlineDivider()
                        fragmentationSection
                        if let summary = aiSummary {
                            LifeOS.HairlineDivider()
                            aiSection(summary)
                        }
                        Spacer(minLength: LifeOS.Spacing.section)
                    }
                    .padding(.horizontal, LifeOS.Spacing.xl)
                }
            }
        }
        .task {
            await generateSummary()
        }
    }

    // MARK: - Close

    private var closeBar: some View {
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
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.sm) {
            Text("week")
                .font(LifeOS.Typography.largeTitle)
                .foregroundStyle(LifeOS.Colors.textPrimary)

            Text(weekRangeLabel)
                .font(LifeOS.Typography.caption)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(0.8)
        }
    }

    // MARK: - Sections

    private var sleepSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("average sleep")

            let avg = weekSessions.isEmpty ? 0 : weekSessions.reduce(0) { $0 + $1.duration } / Double(weekSessions.count)
            Text(formatHours(avg))
                .font(LifeOS.Typography.title)
                .foregroundStyle(LifeOS.Colors.textPrimary)
        }
    }

    private var moodDriftSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("mood drift")

            if weekMoods.count >= 2 {
                let first = weekMoods.last!.moodScore
                let last = weekMoods.first!.moodScore
                let drift = last - first

                Text(String(format: "%+.0f%%", drift * 100))
                    .font(LifeOS.Typography.title)
                    .foregroundStyle(drift >= 0 ? LifeOS.Colors.moodHigh : LifeOS.Colors.moodLow)
            } else {
                Text("—")
                    .font(LifeOS.Typography.title)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            }
        }
    }

    private var topThemesSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("frequent themes")

            let topThemes = Array(themes.prefix(5))
            if topThemes.isEmpty {
                Text("none")
                    .font(LifeOS.Typography.body)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            } else {
                ForEach(topThemes, id: \.id) { theme in
                    HStack {
                        Circle()
                            .fill(LifeOS.Colors.accent)
                            .frame(width: 4, height: 4)
                        Text(theme.name)
                            .font(LifeOS.Typography.body)
                            .foregroundStyle(LifeOS.Colors.textPrimary)
                        Spacer()
                    }
                }
            }
        }
    }

    private var fragmentationSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("fragmentation trend")

            if weekSessions.count >= 2 {
                let first = weekSessions.last!.fragmentationIndex
                let last = weekSessions.first!.fragmentationIndex
                let trend = last - first

                HStack(spacing: LifeOS.Spacing.sm) {
                    Text(trend > 0.1 ? "increasing" : trend < -0.1 ? "decreasing" : "stable")
                        .font(LifeOS.Typography.body)
                        .foregroundStyle(LifeOS.Colors.textPrimary)

                    Text(String(format: "(%+.1f)", trend))
                        .font(LifeOS.Typography.caption)
                        .foregroundStyle(LifeOS.Colors.textSecondary)
                }
            } else {
                Text("—")
                    .font(LifeOS.Typography.body)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
            }
        }
    }

    private func aiSection(_ summary: String) -> some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            sectionLabel("summary")

            Text(summary)
                .font(LifeOS.Typography.body)
                .foregroundStyle(LifeOS.Colors.accentLight)
                .lineSpacing(6)
                .italic()
        }
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(LifeOS.Typography.micro)
            .foregroundStyle(LifeOS.Colors.textSecondary)
            .tracking(1.5)
    }

    private func formatHours(_ hours: Double) -> String {
        let h = Int(hours)
        let m = Int((hours - Double(h)) * 60)
        return "\(h)h \(m)m"
    }

    private var weekRangeLabel: String {
        let end = Date.now
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }

    private func generateSummary() async {
        guard aiEngine.isAvailable else { return }
        isGenerating = true
        defer { isGenerating = false }

        let avgSleep = weekSessions.isEmpty ? 0 : weekSessions.reduce(0) { $0 + $1.duration } / Double(weekSessions.count)

        let moodDrift: Double
        if weekMoods.count >= 2 {
            moodDrift = weekMoods.first!.moodScore - weekMoods.last!.moodScore
        } else {
            moodDrift = 0
        }

        let topThemeNames = Array(themes.prefix(5).map(\.name))

        let fragTrend: String
        if weekSessions.count >= 2 {
            let delta = weekSessions.first!.fragmentationIndex - weekSessions.last!.fragmentationIndex
            fragTrend = delta > 0.1 ? "increasing" : delta < -0.1 ? "decreasing" : "stable"
        } else {
            fragTrend = "insufficient data"
        }

        let stability = sleepEngine.computeStabilityScore(from: Array(weekSessions))
        let consistencyLabel = stability > 0.7 ? "consistent" : stability > 0.4 ? "moderate" : "inconsistent"

        do {
            aiSummary = try await aiEngine.generateWeeklySummary(
                averageSleep: avgSleep,
                moodDrift: moodDrift,
                topThemes: topThemeNames,
                fragmentationTrend: fragTrend,
                sleepConsistency: consistencyLabel
            )
        } catch {
            aiSummary = nil
        }
    }
}
