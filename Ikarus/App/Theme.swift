import SwiftUI

struct Theme {
    // MARK: - Colors (Perplexity Design System)
    static let background = Color(hex: "F9F9F9")
    static let cardBackground = Color.white
    static let inputBackground = Color(hex: "F0F0F0")
    static let inputFieldBackground = Color(hex: "F2F1EE")
    static let primary = Color(hex: "2A7A7F")
    static let primaryDark = Color(hex: "1F5F63")
    static let primaryLight = Color(hex: "3A9A9F")
    static let textPrimary = Color(hex: "1A1A1A")
    static let textSecondary = Color(hex: "555555")
    static let textMuted = Color(hex: "8E8E93")
    static let separator = Color(hex: "E5E5E5")
    static let separatorLight = Color(hex: "F0F0F0")
    static let chipBackground = Color(hex: "F0EFED")
    static let chipBackgroundActive = Color(hex: "2A7A7F")
    static let success = Color(hex: "27AE60")
    static let successBackground = Color(hex: "EDFAF1")
    static let error = Color(hex: "E53935")
    static let errorBackground = Color(hex: "FDECEA")
    static let voiceButton = Color(hex: "38686A")
    static let settingsBackground = Color(hex: "F2F1EE")
    static let avatarBackground = Color(hex: "E0DED9")
    static let settingsCardBackground = Color.white
    static let inlineCodeBackground = Color(hex: "F0EFEB")
    static let attachmentBackground = Color(hex: "EFEFED")
    static let thinkingBackground = Color(hex: "F8F7F4")
    static let shimmerSilver = Color(hex: "C0C0C0")
    static let glossHighlight = Color.white.opacity(0.3)
    static let orbGradientStart = Color(hex: "2A7A7F")
    static let orbGradientEnd = Color(hex: "1F5F63")
    static let orbGloss = Color.white.opacity(0.4)
    static let tabBarBackground = Color.white.opacity(0.95)
    static let tabBarInactive = Color(hex: "8E8E93")
    static let tabBarActive = Color(hex: "2A7A7F")
    static let searchBackground = Color(hex: "F5F5F5")
    static let badgeBackground = Color(hex: "E8F5F5")
    static let badgeText = Color(hex: "2A7A7F")
    static let codeBlockBackground = Color(hex: "F6F6F6")
    static let codeBlockBorder = Color(hex: "E5E5E5")
    static let codeBlockHeader = Color(hex: "F0F0F0")
    static let newsCardBackground = Color.white
    static let newsCategoryBackground = Color(hex: "E8F5F5")
    static let newsCategoryText = Color(hex: "2A7A7F")
    static let threadIconBackground = Color(hex: "F0EFED")
    static let threadCodeIconBackground = Color(hex: "E8F5F5")
    static let modelSelectorBackground = Color.white
    static let modelRowHover = Color(hex: "F8F8F8")
    static let modelRowSelected = Color(hex: "E8F5F5")
    static let pushButtonBackground = Color(hex: "E8F5F5")
    static let searchBackground = Color(hex: "F5F5F5")
    static let badgeBackground = Color(hex: "E8F5F5")
    static let buildStatusIdle = Color(hex: "8E8E93")
    static let buildStatusBuilding = Color(hex: "2A7A7F")
    static let buildStatusSuccess = Color(hex: "27AE60")
    static let buildStatusFailure = Color(hex: "E53935")
    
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
    
    static let orbGradient = LinearGradient(
        colors: [orbGradientStart, orbGradientEnd, orbGradientStart.opacity(0.7)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let glossGradient = LinearGradient(
        colors: [Color.white.opacity(0.6), Color.white.opacity(0.0)],
        startPoint: .top,
        endPoint: .bottom
    )
    
    static let tabBarGradient = LinearGradient(
        colors: [Color.white.opacity(0.0), Color.white.opacity(0.95)],
        startPoint: .top,
        endPoint: .bottom
    )
    
    // MARK: - Dimensions
    static let cornerRadius: CGFloat = 12
    static let inputCornerRadius: CGFloat = 28
    static let chipCornerRadius: CGFloat = 12
    static let pillCornerRadius: CGFloat = 20
    static let sheetCornerRadius: CGFloat = 22
    static let sideMargin: CGFloat = 16
    static let smallSpacing: CGFloat = 6
    static let mediumSpacing: CGFloat = 12
    static let largeSpacing: CGFloat = 20
    static let cardShadowRadius: CGFloat = 4
    static let cardShadowY: CGFloat = 2
    static let cardShadowOpacity: Double = 0.05
    static let inputBarPadding: CGFloat = 12
    static let orbSize: CGFloat = 48
    static let avatarSize: CGFloat = 32
    static let modelIconSize: CGFloat = 40
    static let tabBarHeight: CGFloat = 50
    
    // MARK: - Fonts (SF Pro Text)
    static func titleFont(size: CGFloat = 22, weight: Font.Weight = .light) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func headingFont(size: CGFloat = 17, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func subheadingFont(size: CGFloat = 15, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func bodyFont(size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func captionFont(size: CGFloat = 13, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func captionBoldFont(size: CGFloat = 13, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func smallFont(size: CGFloat = 11, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func smallBoldFont(size: CGFloat = 11, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    static func monospaceFont(size: CGFloat = 14, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
    
    static func tabBarFont(size: CGFloat = 10, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    
    // MARK: - Shadows
    static let cardShadow = ShadowStyle(
        color: Color.black.opacity(cardShadowOpacity),
        radius: cardShadowRadius,
        x: 0,
        y: cardShadowY
    )
    
    static let inputBarShadow = ShadowStyle(
        color: Color.black.opacity(0.08),
        radius: 8,
        x: 0,
        y: -2
    )
    
    static let floatingShadow = ShadowStyle(
        color: Color.black.opacity(0.1),
        radius: 12,
        x: 0,
        y: 4
    )
    
    // MARK: - Animations
    static let defaultAnimation = Animation.easeInOut(duration: 0.2)
    static let springAnimation = Animation.spring(response: 0.3, dampingFraction: 0.7, blendDuration: 0.3)
    static let smoothSpring = Animation.interpolatingSpring(stiffness: 120, damping: 15)
    static let shimmerAnimation = Animation.linear(duration: 1.5).repeatForever(autoreverses: false)
    static let pulseAnimation = Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)
}

// MARK: - Shadow Style
struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - View Extensions for Shadows
extension View {
    func cardShadow(_ style: ShadowStyle = Theme.cardShadow) -> some View {
        self.shadow(color: style.color, radius: style.radius, x: style.x, y: style.y)
    }
    
    func inputBarShadow() -> some View {
        self.shadow(color: Theme.inputBarShadow.color, radius: Theme.inputBarShadow.radius, x: Theme.inputBarShadow.x, y: Theme.inputBarShadow.y)
    }
    
    func floatingShadow() -> some View {
        self.shadow(color: Theme.floatingShadow.color, radius: Theme.floatingShadow.radius, x: Theme.floatingShadow.x, y: Theme.floatingShadow.y)
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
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
