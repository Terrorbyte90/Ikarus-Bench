import SwiftUI

struct ThinkingStepsView: View {
    let steps: [Message.ThinkingStep]
    @State private var expanded = false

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
                    // ✦ Ikarus badge
                    HStack(spacing: 4) {
                        Text("✦")
                            .font(.system(size: 11))
                            .foregroundColor(teal)
                        Text("Ikarus")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(teal)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(teal.opacity(0.1))
                    .clipShape(Capsule())

                    Text("\(completedCount) steg slutförda")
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
        .background(Color(hex: "F2F1EE"))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
