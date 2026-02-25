import Foundation
import SwiftData

@Model
final class SleepSession {
    @Attribute(.unique) var id: UUID
    var start: Date
    var end: Date
    var duration: Double
    var fragmentationIndex: Double
    var sleepDebt: Double
    var createdAt: Date

    init(
        id: UUID = UUID(),
        start: Date,
        end: Date,
        duration: Double,
        fragmentationIndex: Double = 0,
        sleepDebt: Double = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.duration = duration
        self.fragmentationIndex = fragmentationIndex
        self.sleepDebt = sleepDebt
        self.createdAt = createdAt
    }

    var durationFormatted: String {
        let hours = Int(duration)
        let minutes = Int((duration - Double(hours)) * 60)
        return "\(hours)h \(minutes)m"
    }
}
