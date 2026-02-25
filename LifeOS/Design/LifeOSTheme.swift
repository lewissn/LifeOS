import SwiftUI

enum LifeOS {

    // MARK: - Palette

    enum Colors {
        static let background    = Color(.sRGB, red: 0.039, green: 0.039, blue: 0.059, opacity: 1) // #0A0A0F
        static let surface       = Color(.sRGB, red: 0.071, green: 0.071, blue: 0.102, opacity: 1) // #12121A
        static let surfaceRaised = Color(.sRGB, red: 0.098, green: 0.098, blue: 0.133, opacity: 1) // #191922
        static let divider       = Color(.sRGB, red: 0.102, green: 0.102, blue: 0.141, opacity: 1) // #1A1A24
        static let textPrimary   = Color(.sRGB, red: 0.910, green: 0.910, blue: 0.926, opacity: 1) // #E8E8EC
        static let textSecondary = Color(.sRGB, red: 0.420, green: 0.420, blue: 0.483, opacity: 1) // #6B6B7B
        static let accent        = Color(.sRGB, red: 0.357, green: 0.357, blue: 0.541, opacity: 1) // #5B5B8A
        static let accentLight   = Color(.sRGB, red: 0.478, green: 0.478, blue: 0.686, opacity: 1) // #7A7AAF
        static let moodLow       = Color(.sRGB, red: 0.45, green: 0.40, blue: 0.55, opacity: 1)
        static let moodHigh      = Color(.sRGB, red: 0.55, green: 0.70, blue: 0.55, opacity: 1)
    }

    // MARK: - Typography

    enum Typography {
        static let largeTitle = Font.system(size: 34, weight: .light, design: .default)
        static let title      = Font.system(size: 22, weight: .light, design: .default)
        static let headline   = Font.system(size: 17, weight: .regular, design: .default)
        static let body       = Font.system(size: 15, weight: .regular, design: .default)
        static let caption    = Font.system(size: 13, weight: .regular, design: .default)
        static let micro      = Font.system(size: 11, weight: .medium, design: .monospaced)
    }

    // MARK: - Spacing

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let section: CGFloat = 64
    }

    // MARK: - Animation

    enum Motion {
        static let quick    = Animation.easeInOut(duration: 0.2)
        static let standard = Animation.easeInOut(duration: 0.4)
        static let slow     = Animation.easeInOut(duration: 0.8)
        static let drift    = Animation.easeInOut(duration: 2.0)
        static let breathe  = Animation.easeInOut(duration: 3.0).repeatForever(autoreverses: true)
    }

    // MARK: - Divider

    struct HairlineDivider: View {
        var body: some View {
            Rectangle()
                .fill(Colors.divider)
                .frame(height: 0.5)
        }
    }
}
