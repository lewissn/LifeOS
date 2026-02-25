import Foundation
import SwiftData

@Model
final class ThemeTag {
    @Attribute(.unique) var id: UUID
    var name: String
    var frequency: Int
    var createdAt: Date

    @Relationship(inverse: \DreamEntry.themes)
    var dreams: [DreamEntry]?

    init(
        id: UUID = UUID(),
        name: String,
        frequency: Int = 1,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.frequency = frequency
        self.createdAt = createdAt
    }
}
