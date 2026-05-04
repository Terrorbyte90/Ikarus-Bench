import SwiftUI

struct Theme {
    // MARK: - Colors
    static let background = Color("F9F9F9") ?? Color.gray.opacity(0.05)
    static let cardBackground = Color.white
    static let inputBackground = Color("F0F0F0") ?? Color.gray.opacity(0.12)
    static let inputFieldBackground = Color("F2F1EE") ?? Color.gray.opacity(0.1)
    static let primary = Color("2A7A7F") ?? Color.teal
    static let primaryDark = Color("1F5F63") ?? Color.teal.opacity(0.8)
    static let textPrimary = Color("1A1A1A") ?? Color.black
    static let textSecondary = Color("555555") ?? Color.gray
    static let textMuted = Color("8E8E93") ?? Color.gray.opacity(0.7)
    static let separator = Color("BCBCBE") ?? Color.gray.opacity(0.3)
    static let separatorLight = Color.opacity(0.07)
    static let chipBackground = Color("F0EFED") ?? Color.gray.opacity(0.08)
    static let chipBackgroundActive = Color("2A7A7F") ?? Color.teal
    static let success = Color("27AE60") ?? Color.green
    static let successBackground = Color("EDFAF1") ?? Color.green.opacity(0.1)
    static let error = Color("E53935") ?? Color.red
    static let errorBackground = Color("FDECEA") ?? Color.red.opacity(0.1)
    static let voiceButton = Color("38686A") ?? Color.teal.opacity(0.85)
    static let settingsBackground = Color("F2F1EE") ?? Color.gray.opacity(0.15)
    static let avatarBackground = Color("E0DED9") ?? Color.gray.opacity(0.2)
    static let settingsCardBackground = Color.white
    static let inlineCodeBackground = Color("F0EFEB") ?? Color.gray.opacity(0.06)
    static let attachmentBackground = Color("EFEFED") ?? Color.gray.opacity(0.07)
    static let thinkingBackground = Color("F8F7F4") ?? Color.gray.opacity(0.04)
    static let shimmerSilver = Color("C0C0C0") ?? Color.gray
    static let glossHighlight = Color.white.opacity(0.3)
    
    // MARK: - Gradients
    static let primaryGradient = LinearGradient(
        colors: [primary, primaryDark],
        startPoint: .leading,
        endPoint: .trailing
    )
    
    static let shimmerGradient = LinearGradient(
        colors: [shimmerSilver, primary.opacity(0.5), shimmerSilver],
        startPoint: .leading,
        endPoint: .trailing
    )
    
    // MARK: - Dimensions
    static let cornerRadius: CGFloat = 16
    static let inputCornerRadius: CGFloat = 28
    static let chipCornerRadius: CGFloat = 12
    static let pillCornerRadius: CGFloat = 20
    static let sheetCornerRadius: CGFloat = 22
    static let sideMargin: CGFloat = 16
    static let smallSpacing: CGFloat = 6
    static let mediumSpacing: CGFloat = 12
    static let largeSpacing: CGFloat = 20
    
    // MARK: - Fonts
    static func titleFont(size: CGFloat = 28) -> Font {
        .system(size: size, weight: .light, design: .default)
    }
    
    static func headingFont(size: CGFloat = 17) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
    
    static func bodyFont(size: CGFloat = 16) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    
    static func captionFont(size: CGFloat = 13) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    
    static func monospaceFont(size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }
}

// MARK: - Color Extension
extension Color {
    init(_ hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
