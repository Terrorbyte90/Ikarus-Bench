import SwiftUI

// MARK: - ConversationInsightsPanel
struct ConversationInsightsPanel: View {
    @ObservedObject var conversationIntelligence: ConversationIntelligence
    @ObservedObject var adaptivePersonality: AdaptiveAgentPersonality

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(teal)

                Text("Conversation Intelligence")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(textPrimary)

                Spacer()

                Text(adaptivePersonality.agentPersonality)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(textMuted)
            }

            // Current topic & depth
            if let session = conversationIntelligence.activeSession {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Current Topic:")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(textMuted)

                        Text(session.currentTopic ?? "General discussion")
                            .font(.system(size: 12))
                            .foregroundColor(textPrimary)
                    }

                    HStack {
                        Text("Discussion Depth:")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(textMuted)

                        ProgressView(value: Double(min(session.discussionDepth, 10)) / 10.0)
                            .tint(teal)
                            .frame(height: 6)

                        Text("\(session.discussionDepth) levels")
                            .font(.system(size: 11))
                            .foregroundColor(textMuted)
                    }
                }
            }

            // Feedback statistics
            let feedbackPattern = conversationIntelligence.detectConversationPattern()
            if !feedbackPattern.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("This Session")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(textMuted)

                    Text(feedbackPattern)
                        .font(.system(size: 11))
                        .foregroundColor(textPrimary)
                        .lineLimit(2)
                }
            }

            // Agent personality insight
            VStack(alignment: .leading, spacing: 4) {
                Text("Learned Preferences")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(textMuted)

                if !adaptivePersonality.userPreferences.preferredAgents.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(adaptivePersonality.userPreferences.preferredAgents.prefix(2), id: \.self) { agent in
                            Text(agent.displayName)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(teal.opacity(0.8))
                                .clipShape(Capsule())
                        }

                        Text("Verbosity: \(adaptivePersonality.userPreferences.verbosity.rawValue)")
                            .font(.system(size: 10))
                            .foregroundColor(textMuted)
                    }
                } else {
                    Text("Learning your preferences...")
                        .font(.system(size: 11))
                        .foregroundColor(textMuted)
                }
            }
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: "E8E7E3"), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Preview
#Preview {
    ConversationInsightsPanel(
        conversationIntelligence: ConversationIntelligence.shared,
        adaptivePersonality: AdaptiveAgentPersonality.shared
    )
    .padding()
    .background(Color(hex: "F9F9F9"))
}
