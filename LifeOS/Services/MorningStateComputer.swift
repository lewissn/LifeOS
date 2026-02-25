import Foundation

struct MorningStateComputer {

    func compute(
        sleepDebt: Double,
        fragmentationIndex: Double,
        moodScore: Double,
        stabilityScore: Double,
        trend: SleepIntelligenceEngine.SleepMetrics.Trend
    ) -> MorningState {

        // High sleep debt + low mood → heavy
        if sleepDebt > 1.5 && moodScore < 0.35 {
            return .heavy
        }

        // High fragmentation → fragmented
        if fragmentationIndex > 2.0 {
            return .fragmented
        }

        // Low mood + moderate debt → pressured
        if moodScore < 0.3 && sleepDebt > 0.5 {
            return .pressured
        }

        // Improving trend with decent sleep → recovering
        if trend == .improving && sleepDebt < 1.0 {
            return .recovering
        }

        // Good duration + low fragmentation → clear
        if sleepDebt < 0.5 && fragmentationIndex < 1.0 && moodScore > 0.6 {
            return .clear
        }

        // Low debt, moderate mood → light
        if sleepDebt < 1.0 && moodScore > 0.4 {
            return .light
        }

        // High stability, not declining → stable
        if stabilityScore > 0.7 && trend != .declining {
            return .stable
        }

        return .stable
    }
}
