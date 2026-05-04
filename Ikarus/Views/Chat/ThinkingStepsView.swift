import SwiftUI

struct ThinkingStepsView: View {
    let steps: [Message.ThinkingStep]
    @State private var expanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { expanded.toggle() }) {
                HStack(spacing: 8) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.primary)
                    
                    Text("Tankeprocess")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Theme.textSecondary)
                    
                    Spacer()
                    
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textMuted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            
            if expanded {
                VStack(spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        thinkingStepRow(step, index: index)
                        
                        if index < steps.count - 1 {
                            Divider()
                                .padding(.leading, 24)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
        .background(Theme.thinkingBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    @ViewBuilder
    private func thinkingStepRow(_ step: Message.ThinkingStep, index: Int) -> some View {
        HStack(spacing: 10) {
            // Status indicator
            ZStack {
                Circle()
                    .fill(step.isComplete ? Theme.success.opacity(0.2) : Theme.primary.opacity(0.2))
                    .frame(width: 20, height: 20)
                
                if step.isComplete {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Theme.success)
                } else {
                    ProgressView()
                        .scaleEffect(0.6)
                }
            }
            
            Text(step.title)
                .font(.system(size: 13))
                .foregroundColor(step.isComplete ? Theme.textPrimary : Theme.textSecondary)
            
            Spacer()
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    ThinkingStepsView(steps: [
        Message.ThinkingStep(title: "Analyserar frågan", isComplete: true),
        Message.ThinkingStep(title: "Söker information", isComplete: true),
        Message.ThinkingStep(title: "Formulerar svar", isComplete: false, isAnimating: true)
    ])
    .padding()
}
