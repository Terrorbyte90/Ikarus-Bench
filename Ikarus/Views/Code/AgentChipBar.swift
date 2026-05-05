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
        let isSelected = selectedAgent == agent

        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                selectedAgent = agent
                onAgentChanged?(agent)
            }
        } label: {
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
                Group {
                    if isSelected {
                        Capsule().fill(teal)
                    } else {
                        Capsule().fill(Color(hex: "E8E7E3"))
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.03 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isSelected)
    }
}

#Preview {
    AgentChipBar(selectedAgent: .constant(.auto))
        .background(Color(hex: "F9F9F9"))
}
