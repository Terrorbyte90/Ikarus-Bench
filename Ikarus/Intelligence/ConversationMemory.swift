import Foundation

// MARK: - ConversationMemoryItem
struct ConversationMemoryItem {
    let messageId: String
    let content: String
    let agent: AgentType
    let timestamp: Date
    let context: String? // Relevant context från denna tid
}

// MARK: - ConversationMemory
@MainActor
final class ConversationMemory: ObservableObject {
    static let shared = ConversationMemory()

    @Published var memory: [ConversationMemoryItem] = []
    private let maxMemorySize = 30 // Håll senaste 30 meddelanden

    private init() {}

    func addMessage(
        id: String,
        content: String,
        agent: AgentType,
        context: String? = nil
    ) {
        let item = ConversationMemoryItem(
            messageId: id,
            content: content,
            agent: agent,
            timestamp: Date(),
            context: context
        )

        memory.append(item)

        // Behåll bara senaste meddelanden
        if memory.count > maxMemorySize {
            memory.removeFirst()
        }
    }

    func getRecentContext(messageCount: Int = 5) -> String {
        let recentMessages = memory.suffix(messageCount)
        let context = recentMessages.map { item in
            "[\(item.agent.rawValue)] \(item.content.prefix(100))"
        }.joined(separator: "\n")

        return context.isEmpty ? "Ingen tidigare kontext" : context
    }

    func findRelatedPreviousWork(for currentTopic: String) -> [ConversationMemoryItem] {
        let keywords = currentTopic.lowercased().components(separatedBy: " ")
        return memory.filter { item in
            keywords.contains { keyword in
                item.content.lowercased().contains(keyword)
            }
        }
    }

    func reset() {
        memory = []
    }
}
