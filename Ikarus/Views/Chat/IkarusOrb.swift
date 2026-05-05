import SwiftUI

struct IkarusOrb: View {
    @State private var pulse = false
    @State private var shimmer = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                // Outer glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: "2A7A7F").opacity(0.25), Color.clear],
                            center: .center,
                            startRadius: 30,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)
                    .scaleEffect(pulse ? 1.12 : 1.0)
                    .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: pulse)

                // Mid ring
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: "2A7A7F").opacity(0.45), Color(hex: "1A5A5F").opacity(0.6)],
                            center: .init(x: 0.38, y: 0.32),
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .frame(width: 96, height: 96)

                // Core sphere
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: "3AADAF"),
                                Color(hex: "2A7A7F"),
                                Color(hex: "1A5558")
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                // Specular highlight
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(shimmer ? 0.55 : 0.35), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )
                    .frame(width: 36, height: 22)
                    .offset(x: -14, y: -22)
                    .animation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true), value: shimmer)
            }

            Text("Ikarus")
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundColor(Color(hex: "1A1A1A"))
        }
        .onAppear {
            pulse = true
            shimmer = true
        }
    }
}

// MARK: - Color hex init
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

#Preview {
    IkarusOrb()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "F9F9F9"))
}
