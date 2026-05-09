import SwiftUI

// MARK: - AgentChipBar
/// Horisontell scrollbar med agent-chips över chattinput i Code-läge.
struct AgentChipBar: View {
    @Binding var selectedAgent: AgentMode
    var onAgentChanged: ((AgentMode) -> Void)? = nil

    private let teal        = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AgentMode.allCases, id: \.self) { agent in
                    chip(agent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func chip(_ agent: AgentMode) -> some View {
        AgentChip(
            agent: agent,
            isSelected: selectedAgent == agent,
            teal: teal,
            textMuted: textMuted,
            onTap: {
                guard selectedAgent != agent else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                    selectedAgent = agent
                    onAgentChanged?(agent)
                }
            }
        )
    }
}

// MARK: - AgentChip

private struct AgentChip: View {
    let agent: AgentMode
    let isSelected: Bool
    let teal: Color
    let textMuted: Color
    let onTap: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 5) {
                Image(systemName: agent.icon)
                    .font(.system(size: 12, weight: .medium))
                Text(agent.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
            }
            .foregroundColor(isSelected ? .white : textMuted)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(isSelected ? teal : Color(hex: "E8E7E3"))
            )
        }
        .buttonStyle(.plain)
        // Accessibility: tydlig label för screen readers (bug #24)
        .accessibilityLabel("\(agent.rawValue)-agent\(isSelected ? ", vald" : "")")
        .accessibilityHint(isSelected ? "Aktiv agent" : "Tryck för att välja \(agent.rawValue)-agenten")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .scaleEffect(isPressed ? 0.93 : (isSelected ? 1.03 : 1.0))
        .animation(.spring(response: 0.25, dampingFraction: 0.68), value: isSelected)
        .animation(.spring(response: 0.2, dampingFraction: 0.65), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

#Preview {
    AgentChipBar(selectedAgent: .constant(.auto))
        .background(Color(hex: "F9F9F9"))
}
