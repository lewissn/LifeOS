import SwiftUI
import SwiftData

struct MorningView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SleepSession.createdAt, order: .reverse) private var sleepSessions: [SleepSession]
    @Query(sort: \WakeState.date, order: .reverse) private var wakeStates: [WakeState]
    @Query(sort: \DreamEntry.createdAt, order: .reverse) private var recentDreams: [DreamEntry]

    @State private var moodScore: Double = 0.5
    @State private var orientationLine: String = ""
    @State private var morningState: MorningState = .stable
    @State private var hasLoggedMood = false
    @State private var isGenerating = false

    private let sleepEngine = SleepIntelligenceEngine()
    private let stateComputer = MorningStateComputer()
    private let aiEngine = AIExpressionEngine()

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                    .frame(minHeight: LifeOS.Spacing.section)

                stateSection

                Spacer()
                    .frame(height: LifeOS.Spacing.xxl)

                orientationSection

                Spacer()

                moodSection

                Spacer()
                    .frame(height: LifeOS.Spacing.section)
            }
            .padding(.horizontal, LifeOS.Spacing.xl)
        }
        .task {
            await computeMorningState()
        }
    }

    // MARK: - Sections

    private var stateSection: some View {
        StateIndicator(state: morningState, showLabel: true)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var orientationSection: some View {
        Group {
            if isGenerating {
                ProgressView()
                    .tint(LifeOS.Colors.accent)
                    .scaleEffect(0.6)
            } else {
                Text(orientationLine.isEmpty ? " " : orientationLine)
                    .font(LifeOS.Typography.title)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .transition(.opacity)
                    .animation(LifeOS.Motion.slow, value: orientationLine)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, LifeOS.Spacing.md)
    }

    private var moodSection: some View {
        VStack(spacing: LifeOS.Spacing.md) {
            MoodSlider(value: $moodScore) {
                Task { await saveMoodAndRegenerate() }
            }

            if hasLoggedMood {
                Text("logged")
                    .font(LifeOS.Typography.micro)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.horizontal, LifeOS.Spacing.md)
    }

    // MARK: - Logic

    private func computeMorningState() async {
        guard let metrics = sleepEngine.computeMetrics(from: sleepSessions) else {
            morningState = .stable
            orientationLine = "No sleep data yet."
            return
        }

        let previousMood = wakeStates.first?.moodScore ?? 0.5

        morningState = stateComputer.compute(
            sleepDebt: metrics.sleepDebt,
            fragmentationIndex: metrics.fragmentationIndex,
            moodScore: previousMood,
            stabilityScore: metrics.stabilityScore,
            trend: metrics.trend
        )

        await generateOrientation(metrics: metrics, mood: previousMood)
    }

    private func generateOrientation(metrics: SleepIntelligenceEngine.SleepMetrics, mood: Double) async {
        guard aiEngine.isAvailable else {
            orientationLine = fallbackOrientationLine()
            return
        }

        isGenerating = true
        defer { isGenerating = false }

        let recentThemes = recentDreams
            .prefix(5)
            .flatMap { $0.themes.map(\.name) }
            .uniqued()

        do {
            orientationLine = try await aiEngine.generateOrientationLine(
                state: morningState,
                sleepDebt: metrics.sleepDebt,
                fragmentationIndex: metrics.fragmentationIndex,
                moodScore: mood,
                recentThemes: recentThemes
            )
        } catch {
            orientationLine = fallbackOrientationLine()
        }
    }

    private func saveMoodAndRegenerate() async {
        hasLoggedMood = true

        let wakeState = WakeState(
            moodScore: moodScore,
            morningState: morningState.rawValue
        )
        modelContext.insert(wakeState)
        try? modelContext.save()

        if let metrics = sleepEngine.computeMetrics(from: sleepSessions) {
            morningState = stateComputer.compute(
                sleepDebt: metrics.sleepDebt,
                fragmentationIndex: metrics.fragmentationIndex,
                moodScore: moodScore,
                stabilityScore: metrics.stabilityScore,
                trend: metrics.trend
            )
            await generateOrientation(metrics: metrics, mood: moodScore)
        }
    }

    private func fallbackOrientationLine() -> String {
        switch morningState {
        case .clear:      return "Rest was full. You're clear."
        case .light:      return "Sleep was adequate. Steady start."
        case .heavy:      return "Short night. Pace may be slower."
        case .fragmented: return "Rest was broken. Mind may drift."
        case .pressured:  return "Pressure present. Go gently."
        case .recovering: return "Pattern improving. Hold the line."
        case .stable:     return "Consistent rest. Steady ground."
        }
    }
}

// MARK: - Sequence Extension

private extension Sequence where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
