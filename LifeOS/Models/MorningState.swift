import SwiftUI

enum MorningState: String, Codable, CaseIterable {
    case clear
    case light
    case heavy
    case fragmented
    case pressured
    case recovering
    case stable

    var label: String {
        rawValue.capitalized
    }

    var indicatorColor: Color {
        switch self {
        case .clear:       return Color(.sRGB, red: 0.55, green: 0.70, blue: 0.55, opacity: 1)
        case .light:       return Color(.sRGB, red: 0.60, green: 0.65, blue: 0.75, opacity: 1)
        case .heavy:       return Color(.sRGB, red: 0.45, green: 0.40, blue: 0.55, opacity: 1)
        case .fragmented:  return Color(.sRGB, red: 0.60, green: 0.50, blue: 0.45, opacity: 1)
        case .pressured:   return Color(.sRGB, red: 0.55, green: 0.40, blue: 0.40, opacity: 1)
        case .recovering:  return Color(.sRGB, red: 0.50, green: 0.55, blue: 0.65, opacity: 1)
        case .stable:      return Color(.sRGB, red: 0.50, green: 0.55, blue: 0.60, opacity: 1)
        }
    }
}
