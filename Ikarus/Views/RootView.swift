import SwiftUI

/// RootView — bestämmer vilket flöde som visas:
/// Onboarding (första gången) → MainTabView
struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @StateObject private var storage = StorageService.shared

    var body: some View {
        if hasCompletedOnboarding {
            MainTabView()
                .transition(.opacity)
        } else {
            OnboardingView(onComplete: {
                withAnimation(.easeInOut(duration: 0.4)) {
                    hasCompletedOnboarding = true
                }
            })
            .transition(.opacity)
        }
    }
}

// MARK: - Onboarding (enkel, kan byggas ut)

struct OnboardingView: View {
    var onComplete: () -> Void

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    @State private var animateOrb = false
    @State private var showContent = false

    var body: some View {
        ZStack {
            Color(hex: "F9F9F9").ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Orb
                ZStack {
                    // Outer glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [teal.opacity(0.15), teal.opacity(0)],
                                center: .center,
                                startRadius: 40,
                                endRadius: 120
                            )
                        )
                        .frame(width: 200, height: 200)
                        .scaleEffect(animateOrb ? 1.15 : 0.95)
                        .animation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true), value: animateOrb)

                    // Main orb
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "3A9AA0"), Color(hex: "1A5A5F")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 96)
                        .shadow(color: teal.opacity(0.35), radius: 24, x: 0, y: 8)

                    // Shimmer
                    Ellipse()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.35), Color.white.opacity(0)],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )
                        .frame(width: 48, height: 28)
                        .offset(x: -10, y: -18)
                        .allowsHitTesting(false)

                    Text("ι")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundColor(.white)
                }
                .opacity(showContent ? 1 : 0)
                .scaleEffect(showContent ? 1 : 0.7)

                .padding(.bottom, 40)

                // Text
                VStack(spacing: 12) {
                    Text("Ikarus")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(textPrimary)

                    Text("Din intelligenta assistent.\nAlltid med dig.")
                        .font(.system(size: 17))
                        .foregroundColor(textMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .opacity(showContent ? 1 : 0)
                .offset(y: showContent ? 0 : 20)

                Spacer()

                // CTA
                Button(action: onComplete) {
                    Text("Kom igång")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(teal)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
                .opacity(showContent ? 1 : 0)
                .offset(y: showContent ? 0 : 30)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.2)) {
                showContent = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                animateOrb = true
            }
        }
    }
}

#Preview {
    RootView()
}
