import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    init(argb: UInt32) {
        self.init(hex: argb & 0xFFFFFF, alpha: Double((argb >> 24) & 0xFF) / 255)
    }
}

enum Palette {
    static let background = Color(hex: 0x1E0D05)
    static let onBackground = Color(hex: 0xFBEEE2)
    static let onSurfaceVariant = Color(hex: 0xE9D3C2)
    static let primary = Color(hex: 0xFFC795)
    static let tertiaryContainer = Color(hex: 0x424B22)
    static let onTertiaryContainer = Color(hex: 0xDFE8B0)
    static let errorContainer = Color(hex: 0x93000A)
    static let onErrorContainer = Color(hex: 0xFFDAD6)
    static let error = Color(hex: 0xFFB4AB)
    static let accent = Color(hex: 0xFFD7B0)
    static let iconTint = Color(hex: 0xFFF1E0)
    static let checkTint = Color(hex: 0xFFD9B0)
    static let bulletText = Color(argb: 0xF5FFF6EC)
    static let pillContainer = Color(argb: 0x33FFECC8)
    static let pillContent = Color(hex: 0xFFF1D8)
    static let divider = Color.white.opacity(0.12)
    static let glow = Color(argb: 0x66FF7A00)
    static let textShadow = Color(argb: 0x80501400)
}

enum AppFont {
    static let displayMedium = Font.system(size: 45, weight: .regular)
    static let headlineMedium = Font.system(size: 28, weight: .regular)
    static let headlineSmall = Font.system(size: 24, weight: .regular)
    static let titleLarge = Font.system(size: 22, weight: .regular)
    static let titleMedium = Font.system(size: 16, weight: .medium)
    static let titleSmall = Font.system(size: 14, weight: .medium)
    static let bodyLarge = Font.system(size: 16, weight: .regular)
    static let bodyMedium = Font.system(size: 14, weight: .regular)
    static let bodySmall = Font.system(size: 12, weight: .regular)
    static let labelLarge = Font.system(size: 14, weight: .medium)
    static let labelMedium = Font.system(size: 12, weight: .medium)
    static let labelSmall = Font.system(size: 11, weight: .medium)
    static let button = Font.system(size: 16, weight: .bold)
}

enum Layout {
    static let contentMaxWidth: CGFloat = 640
}

extension View {
    func glow() -> some View {
        shadow(color: Palette.glow, radius: 20)
    }

    func mutedText() -> some View {
        foregroundStyle(Palette.onSurfaceVariant)
    }
}
