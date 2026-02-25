import Foundation
import SwiftData

@Model
final class WakeState {
    @Attribute(.unique) var id: UUID
    var date: Date
    var moodScore: Double
    var morningState: String
    var orientationLine: String?

    init(
        id: UUID = UUID(),
        date: Date = .now,
        moodScore: Double = 0.5,
        morningState: String = MorningState.stable.rawValue,
        orientationLine: String? = nil
    ) {
        self.id = id
        self.date = date
        self.moodScore = moodScore
        self.morningState = morningState
        self.orientationLine = orientationLine
    }

    var state: MorningState {
        MorningState(rawValue: morningState) ?? .stable
    }
}
