import SwiftUI

/// RootView — bestämmer vilket flöde som visas:
/// Onboarding (första gången) → MainTabView
struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @ObservedObject private var storage = StorageService.shared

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

// MARK: - Onboarding

struct OnboardingView: View {
    var onComplete: () -> Void

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    @State private var pulse = false
    @State private var showContent = false
    @State private var shimmerOffset: CGFloat = -1

    var body: some View {
        ZStack {
            Color(hex: "F9F9F9").ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Elegant emblem
                ZStack {
                    // Outermost ambient glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [teal.opacity(0.10), teal.opacity(0.04), teal.opacity(0)],
                                center: .center,
                                startRadius: 30,
                                endRadius: 140
                            )
                        )
                        .frame(width: 240, height: 240)
                        .scaleEffect(pulse ? 1.08 : 0.96)
                        .animation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true), value: pulse)

                    // Mid glow ring
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [teal.opacity(0.25), teal.opacity(0.08), teal.opacity(0.25)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                        .frame(width: 160, height: 160)
                        .scaleEffect(pulse ? 1.04 : 0.98)
                        .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true).delay(0.3), value: pulse)

                    // Main orb
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "4AB0B6"), Color(hex: "1A5A5F")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 88, height: 88)
                        .shadow(color: teal.opacity(0.3), radius: 20, x: 0, y: 6)

                    // Inner highlight
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.white.opacity(0.30), Color.white.opacity(0)],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 50
                            )
                        )
                        .frame(width: 60, height: 60)
                        .offset(x: -8, y: -10)
                        .allowsHitTesting(false)

                    // Ikarus letter
                    Text("ι")
                        .font(.system(size: 36, weight: .regular))
                        .foregroundColor(.white.opacity(0.92))
                }
                .opacity(showContent ? 1 : 0)
                .scaleEffect(showContent ? 1 : 0.75)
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
                        .shadow(color: teal.opacity(0.25), radius: 12, x: 0, y: 4)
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
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000)
                pulse = true
            }
        }
    }
}

#Preview {
    RootView()
}
