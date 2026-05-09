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
/// Håller en in-memory historik av konversationen för snabb åtkomst av kontext.
/// Hanterar 30 senaste meddelanden och förhindrar stale data via reset vid nytt samtal.
@MainActor
final class ConversationMemory: ObservableObject {
    static let shared = ConversationMemory()

    @Published private(set) var memory: [ConversationMemoryItem] = []
    private let maxMemorySize = 30

    private init() {}

    // MARK: - Lägg till meddelande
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

        // Håll rullande fönster av senaste meddelanden
        if memory.count > maxMemorySize {
            memory.removeFirst()
        }
    }

    // MARK: - Kontext-strängar

    /// Returnerar en kompakt kontext-sträng av de N senaste meddelandena.
    /// Klipper inte hårt på 100 tecken – använder i stället dynamisk trunkering baserat på
    /// meddelandeantalet för att hålla total storlek rimlig.
    func getRecentContext(messageCount: Int = 5) -> String {
        guard !memory.isEmpty else { return "Ingen tidigare kontext" }

        let recentItems = memory.suffix(messageCount)
        // Dynamisk klippning: fler meddelanden → kortare utdrag per meddelande
        let maxCharsPerMessage = max(120, 600 / recentItems.count)

        let lines = recentItems.map { item -> String in
            let truncated = item.content.count > maxCharsPerMessage
                ? String(item.content.prefix(maxCharsPerMessage)) + "…"
                : item.content
            return "[\(item.agent.rawValue)] \(truncated)"
        }

        return lines.joined(separator: "\n")
    }

    /// Returnerar en kontext-sträng med tidsstämplar för debugging/logging.
    func getRecentContextWithTimestamps(messageCount: Int = 5) -> String {
        guard !memory.isEmpty else { return "Ingen tidigare kontext" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated

        let recentItems = memory.suffix(messageCount)
        let lines = recentItems.map { item -> String in
            let time = formatter.localizedString(for: item.timestamp, relativeTo: Date())
            let truncated = item.content.count > 200
                ? String(item.content.prefix(200)) + "…"
                : item.content
            return "[\(item.agent.rawValue) \(time)] \(truncated)"
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Sök relaterat arbete
    /// Hittar meddelanden som är relaterade till ett ämne.
    /// Använder multi-token matching för att undvika falska positiver från korta ord.
    func findRelatedPreviousWork(for currentTopic: String) -> [ConversationMemoryItem] {
        // Tokenisera ämnet – ta bara ord med mer än 3 tecken
        let keywords = currentTopic
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 3 }

        guard !keywords.isEmpty else { return [] }

        return memory.filter { item in
            let lowerContent = item.content.lowercased()
            // Kräv att minst 2 nyckelord matchar (eller minst ett om det bara finns ett)
            let matches = keywords.filter { lowerContent.contains($0) }.count
            let threshold = min(2, keywords.count)
            return matches >= threshold
        }
    }

    // MARK: - Stale-data reset
    /// Nollställer konversationsminnet. Anropas vid nytt samtal/ny tråd.
    func reset() {
        memory = []
    }

    // MARK: - Komprimerad kontext för systemprompt
    /// Returnerar en kompakt kontext-sträng lämplig för injektion i en systemprompt.
    /// Begränsas till ~800 tecken för att inte ta för mycket av kontextfönstret.
    func compactContextString(messageCount: Int = 8, maxLength: Int = 800) -> String {
        guard !memory.isEmpty else { return "" }

        let recent = memory.suffix(messageCount)
        var result = "Senaste konversation:\n"

        for item in recent {
            let line = "[\(item.agent.rawValue)] \(item.content.prefix(150))\n"
            if result.count + line.count > maxLength { break }
            result += line
        }

        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
