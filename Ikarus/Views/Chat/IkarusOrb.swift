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

#Preview {
    IkarusOrb()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "F9F9F9"))
}
