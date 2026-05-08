import SwiftUI

struct ThinkingStepsView: View {
    let steps: [Message.ThinkingStep]
    @State private var expanded = true

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    private var completedCount: Int {
        steps.filter { $0.isComplete }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { expanded.toggle() } }) {
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Tänker")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(teal)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(teal.opacity(0.1))
                    .clipShape(Capsule())

                    Text(completedCount == steps.count ? "\(completedCount) steg" : "\(completedCount)/\(steps.count) steg")
                        .font(.system(size: 13))
                        .foregroundColor(textMuted)

                    Spacer()

                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)

            // Expanded steps
            if expanded {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        HStack(spacing: 10) {
                            // Status dot
                            ZStack {
                                Circle()
                                    .fill(step.isComplete ? teal.opacity(0.15) : Color(hex: "E8E7E3"))
                                    .frame(width: 18, height: 18)
                                if step.isComplete {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(teal)
                                } else {
                                    ProgressView()
                                        .scaleEffect(0.55)
                                        .tint(teal)
                                }
                            }

                            Text(step.title)
                                .font(.system(size: 13))
                                .foregroundColor(step.isComplete ? textPrimary : textMuted)
                                .overlay(
                                    step.isAnimating || (!step.isComplete && !steps.allSatisfy({ $0.isComplete }))
                                        ? Text(step.title)
                                            .font(.system(size: 13))
                                            .foregroundColor(teal)
                                            .opacity(0.6)
                                            .shadow(color: teal.opacity(0.5), radius: 4)
                                            .shadow(color: teal.opacity(0.3), radius: 8)
                                            .blendMode(.screen)
                                            .allowsHitTesting(false)
                                        : nil
                                )

                            Spacer()
                        }
                        .padding(.vertical, 7)
                        .padding(.horizontal, 12)

                        if index < steps.count - 1 {
                            Divider()
                                .padding(.leading, 40)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.95), Color(hex: "EEF6F5")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(teal.opacity(0.16), lineWidth: 1)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: teal.opacity(0.08), radius: 12, x: 0, y: 5)
    }
}

#Preview {
    ThinkingStepsView(steps: [
        Message.ThinkingStep(title: "Förstår frågan", isComplete: true),
        Message.ThinkingStep(title: "Söker i minnet", isComplete: true),
        Message.ThinkingStep(title: "Formulerar svar", isComplete: false, isAnimating: true)
    ])
    .padding()
    .background(Color(hex: "F9F9F9"))
}
