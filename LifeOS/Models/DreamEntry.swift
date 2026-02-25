import Foundation
import SwiftData

@Model
final class DreamEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    var text: String
    var condensedText: String?
    var emotionalTone: String?
    var intensityScore: Double?
    var themes: [ThemeTag]
    var createdAt: Date

    init(
        id: UUID = UUID(),
        date: Date = .now,
        text: String,
        condensedText: String? = nil,
        emotionalTone: String? = nil,
        intensityScore: Double? = nil,
        themes: [ThemeTag] = [],
        createdAt: Date = .now
    ) {
        self.id = id
        self.date = date
        self.text = text
        self.condensedText = condensedText
        self.emotionalTone = emotionalTone
        self.intensityScore = intensityScore
        self.themes = themes
        self.createdAt = createdAt
    }
}
