import Foundation
import FoundationModels

@Generable
struct ThemeSuggestions {
    @Guide(description: "3 to 5 recurring psychological themes as single words or short phrases. Avoid clinical language.")
    var themes: [String]
}

@Observable
final class AIExpressionEngine {

    private(set) var isAvailable = false

    init() {
        isAvailable = SystemLanguageModel.default.availability == .available
    }

    // MARK: - Dream Condensation

    func condenseDream(_ text: String) async throws -> String {
        let session = LanguageModelSession(
            instructions: """
            Condense the following dream into one precise, emotionally neutral sentence. \
            Avoid interpretation. Avoid symbolism analysis. Be concise. \
            Return only the single sentence, nothing else.
            """
        )
        let response = try await session.respond(to: text)
        return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Theme Suggestion

    func suggestThemes(for dreamText: String) async throws -> [String] {
        let session = LanguageModelSession(
            instructions: """
            Extract recurring psychological themes from dream text. \
            Use single-word or short-phrase tags. \
            Avoid clinical language. Return 3 to 5 themes.
            """
        )
        let result = try await session.respond(
            to: dreamText,
            generating: ThemeSuggestions.self
        )
        return result.themes
    }

    // MARK: - Morning Orientation

    func generateOrientationLine(
        state: MorningState,
        sleepDebt: Double,
        fragmentationIndex: Double,
        moodScore: Double,
        recentThemes: [String]
    ) async throws -> String {
        let themesContext = recentThemes.isEmpty ? "None noted." : recentThemes.joined(separator: ", ")

        let prompt = """
        Current state: \(state.label)
        Sleep debt: \(String(format: "%.1f", sleepDebt)) hours
        Fragmentation: \(String(format: "%.2f", fragmentationIndex))
        Mood: \(String(format: "%.0f", moodScore * 100))%
        Recent dream themes: \(themesContext)
        """

        let session = LanguageModelSession(
            instructions: """
            Generate a single calm orientation sentence based on the sleep and mood data provided. \
            No advice. No encouragement. No cheerleading. No metaphor. \
            Observational tone only. One sentence maximum. \
            Examples of good output: \
            "Rest was uneven. Mind is active." \
            "Sleep stabilising. You're clear." \
            "Short night. Energy may fluctuate." \
            "Pressure themes increasing."
            """
        )
        let response = try await session.respond(to: prompt)
        return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Weekly Summary

    func generateWeeklySummary(
        averageSleep: Double,
        moodDrift: Double,
        topThemes: [String],
        fragmentationTrend: String,
        sleepConsistency: String
    ) async throws -> String {
        let prompt = """
        Average sleep: \(String(format: "%.1f", averageSleep)) hours
        Mood drift: \(String(format: "%.0f", moodDrift * 100))%
        Top themes: \(topThemes.joined(separator: ", "))
        Fragmentation trend: \(fragmentationTrend)
        Sleep consistency: \(sleepConsistency)
        """

        let session = LanguageModelSession(
            instructions: """
            Write a single short paragraph (2-3 sentences) summarising the week's sleep and mental patterns. \
            No advice. No recommendations. Observational tone only. \
            Example: "Sleep consistency improved. Pressure themes present. Mood stable overall."
            """
        )
        let response = try await session.respond(to: prompt)
        return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
