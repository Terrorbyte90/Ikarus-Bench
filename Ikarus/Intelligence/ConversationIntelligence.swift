import Foundation

// MARK: - ConversationThread
struct ConversationSession {
    let id: String = UUID().uuidString
    var messages: [ConversationMessage] = []
    var currentTopic: String?
    var discussionDepth: Int = 0 // Hur djupt vi gått in i ett ämne
    var pivotPoints: [Int] = [] // Index där användaren bytte ämne

    mutating func addMessage(_ msg: ConversationMessage) {
        messages.append(msg)
        updateTopicTracking()
    }

    private mutating func updateTopicTracking() {
        guard let lastMsg = messages.last else { return }

        if let prevMsg = messages.dropLast().last {
            let similarity = topicSimilarity(prevMsg.content, lastMsg.content)
            if similarity < 0.3 {
                // Pivot detected
                pivotPoints.append(messages.count - 1)
                currentTopic = extractTopic(from: lastMsg.content)
                discussionDepth = 1
            } else {
                discussionDepth += 1
            }
        } else {
            currentTopic = extractTopic(from: lastMsg.content)
        }
    }

    private func topicSimilarity(_ text1: String, _ text2: String) -> Double {
        let words1 = Set(text1.lowercased().components(separatedBy: " "))
        let words2 = Set(text2.lowercased().components(separatedBy: " "))
        let intersection = words1.intersection(words2).count
        let union = words1.union(words2).count
        return union == 0 ? 0 : Double(intersection) / Double(union)
    }

    private func extractTopic(from text: String) -> String {
        let nouns = text.lowercased().components(separatedBy: " ").filter { word in
            !["the", "a", "an", "is", "to", "for", "and", "or", "if", "do", "we", "you", "i"].contains(word)
        }
        return nouns.prefix(3).joined(separator: " ")
    }
}

// MARK: - ConversationMessage
struct ConversationMessage {
    let id: String
    let content: String
    let agent: AgentType
    let timestamp: Date
    let context: String?
    let feedback: UserFeedback? // Hur användaren reagerade

    enum UserFeedback {
        case accepted
        case rejected
        case refined(String) // Användaren förfinare svaret
        case ignored
    }
}

// MARK: - ConversationIntelligence
@MainActor
final class ConversationIntelligence: ObservableObject {
    static let shared = ConversationIntelligence()

    @Published var activeSession: ConversationSession?
    @Published var sessionHistory: [ConversationSession] = []
    @Published var conversationInsight: String = ""

    private init() {}

    func startNewSession() {
        if let active = activeSession {
            sessionHistory.append(active)
        }
        activeSession = ConversationSession()
    }

    func addMessage(
        id: String,
        content: String,
        agent: AgentType,
        context: String?
    ) {
        guard var session = activeSession else { return }

        let msg = ConversationMessage(
            id: id,
            content: content,
            agent: agent,
            timestamp: Date(),
            context: context,
            feedback: nil
        )

        session.addMessage(msg)
        activeSession = session
        updateConversationInsight()
    }

    func recordFeedback(for messageId: String, feedback: ConversationMessage.UserFeedback) {
        guard var session = activeSession else { return }

        if let idx = session.messages.firstIndex(where: { $0.id == messageId }) {
            var msg = session.messages[idx]
            var newMsg = ConversationMessage(
                id: msg.id,
                content: msg.content,
                agent: msg.agent,
                timestamp: msg.timestamp,
                context: msg.context,
                feedback: feedback
            )
            session.messages[idx] = newMsg
            activeSession = session
        }
    }

    // MARK: - Multi-turn understanding
    func getConversationContext(depth: Int = 5) -> String {
        guard let session = activeSession else { return "Ingen kontext" }

        let relevant = session.messages.suffix(depth).map { msg in
            "[\(msg.agent.rawValue)] \(msg.content.prefix(150))"
        }.joined(separator: "\n---\n")

        return """
        **Diskussionskontext:**
        Ämne: \(session.currentTopic ?? "Okänt")
        Djup: \(session.discussionDepth) nivåer

        \(relevant)
        """
    }

    func wasTopicAlreadyDiscussed(_ topic: String) -> [ConversationMessage] {
        let allMessages = (sessionHistory + [activeSession].compactMap { $0 }).flatMap { $0.messages }
        let keywords = topic.lowercased().components(separatedBy: " ")

        return allMessages.filter { msg in
            keywords.contains { keyword in
                msg.content.lowercased().contains(keyword)
            }
        }
    }

    func detectConversationPattern() -> String {
        guard let session = activeSession else { return "" }

        // Detekterar mönster: Fråga → Svar → Förfining → Acceptance
        let feedbackCounts = session.messages.reduce(into: [String: Int]()) { dict, msg in
            guard let feedback = msg.feedback else { return }
            let key: String
            switch feedback {
            case .accepted: key = "Godkänd"
            case .rejected: key = "Förkastades"
            case .refined: key = "Förfinad"
            case .ignored: key = "Ignorerad"
            }
            dict[key, default: 0] += 1
        }

        return feedbackCounts.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
    }

    private func updateConversationInsight() {
        guard let session = activeSession else { return }

        let pattern = detectConversationPattern()
        let depth = session.discussionDepth
        let topic = session.currentTopic ?? "Okänt"

        conversationInsight = "Diskuterar '\(topic)' på djup \(depth). Feedback: \(pattern)"
    }
}
