import Foundation
import SwiftData

@Observable
final class SleepIntelligenceEngine {

    private let baselineWindow = 14
    private let stabilityWindow = 7

    struct SleepMetrics {
        let baseline: Double
        let lastNightDuration: Double
        let sleepDebt: Double
        let fragmentationIndex: Double
        let stabilityScore: Double
        let trend: Trend

        enum Trend {
            case improving, declining, stable
        }
    }

    func computeMetrics(from sessions: [SleepSession]) -> SleepMetrics? {
        guard let lastNight = sessions.first else { return nil }

        let baseline = computeBaseline(from: sessions)
        let debt = max(0, baseline - lastNight.duration)
        let fragmentation = lastNight.fragmentationIndex
        let stability = computeStabilityScore(from: sessions)
        let trend = computeTrend(from: sessions)

        return SleepMetrics(
            baseline: baseline,
            lastNightDuration: lastNight.duration,
            sleepDebt: debt,
            fragmentationIndex: fragmentation,
            stabilityScore: stability,
            trend: trend
        )
    }

    /// Rolling 14-day average duration.
    func computeBaseline(from sessions: [SleepSession]) -> Double {
        let recent = Array(sessions.prefix(baselineWindow))
        guard !recent.isEmpty else { return 8.0 }
        return recent.reduce(0.0) { $0 + $1.duration } / Double(recent.count)
    }

    /// Baseline - last night duration. Clamped to >= 0.
    func computeSleepDebt(baseline: Double, lastNight: Double) -> Double {
        max(0, baseline - lastNight)
    }

    /// Number of awakenings / total sleep time (hours).
    func computeFragmentationIndex(awakenings: Int, duration: TimeInterval) -> Double {
        let hours = duration / 3600.0
        guard hours > 0 else { return 0 }
        return Double(awakenings) / hours
    }

    /// Variance in bedtime over the stability window (7 days).
    /// Lower is more stable. Returns a 0–1 score where 1 = perfectly stable.
    func computeStabilityScore(from sessions: [SleepSession]) -> Double {
        let recent = Array(sessions.prefix(stabilityWindow))
        guard recent.count >= 2 else { return 1.0 }

        let calendar = Calendar.current
        let bedtimeMinutes = recent.map { session -> Double in
            let components = calendar.dateComponents([.hour, .minute], from: session.start)
            var minutes = Double(components.hour ?? 0) * 60 + Double(components.minute ?? 0)
            if minutes < 720 { minutes += 1440 }
            return minutes
        }

        let mean = bedtimeMinutes.reduce(0, +) / Double(bedtimeMinutes.count)
        let variance = bedtimeMinutes.reduce(0.0) { $0 + pow($1 - mean, 2) } / Double(bedtimeMinutes.count)
        let stdDev = sqrt(variance)

        let maxReasonableStdDev: Double = 120
        return max(0, 1.0 - (stdDev / maxReasonableStdDev))
    }

    private func computeTrend(from sessions: [SleepSession]) -> SleepMetrics.Trend {
        guard sessions.count >= 4 else { return .stable }

        let recentHalf = Array(sessions.prefix(sessions.count / 2))
        let olderHalf = Array(sessions.suffix(sessions.count / 2))

        let recentAvg = recentHalf.reduce(0.0) { $0 + $1.duration } / Double(recentHalf.count)
        let olderAvg = olderHalf.reduce(0.0) { $0 + $1.duration } / Double(olderHalf.count)

        let delta = recentAvg - olderAvg
        if delta > 0.25 { return .improving }
        if delta < -0.25 { return .declining }
        return .stable
    }

    func createSession(
        start: Date,
        end: Date,
        asleepDuration: TimeInterval,
        awakenings: Int,
        existingSessions: [SleepSession]
    ) -> SleepSession {
        let durationHours = asleepDuration / 3600.0
        let fragmentation = computeFragmentationIndex(awakenings: awakenings, duration: asleepDuration)
        let baseline = computeBaseline(from: existingSessions)
        let debt = computeSleepDebt(baseline: baseline, lastNight: durationHours)

        return SleepSession(
            start: start,
            end: end,
            duration: durationHours,
            fragmentationIndex: fragmentation,
            sleepDebt: debt
        )
    }
}
