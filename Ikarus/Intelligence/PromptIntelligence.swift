import Foundation

@MainActor
class PromptIntelligence: ObservableObject {
    static let shared = PromptIntelligence()
    
    private init() {}
    
    enum RequestType {
        case status
        case conversation
        case direct
    }
    
    func classifyRequest(_ text: String) -> RequestType {
        let lower = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        if lower.hasPrefix("status") || lower.hasPrefix("vad gör du") || lower.hasPrefix("what are you doing") {
            return .status
        }
        
        let conversationPatterns = ["tack", "ok", "okej", "bra", "super", "hej då", "bye", "thanks", "hej", "hallå"]
        if conversationPatterns.contains(where: { lower.hasPrefix($0) }) {
            return .conversation
        }
        
        return .direct
    }
    
    func estimateComplexity(_ text: String) -> String {
        let lower = text.lowercased()
        let multiStep = lower.contains("och sen") || lower.contains("därefter") || lower.contains("first") || lower.contains("then")
        let codeWords = ["code", "bug", "crash", "repo", "branch", "pull request", "commit", "kod", "bugg", "krasch"]
        let hasCodeWords = codeWords.contains { lower.contains($0) }
        let researchWords = ["research", "analysera", "compare", "jämför"]
        let hasResearchWords = researchWords.contains { lower.contains($0) }
        
        return (multiStep || hasCodeWords || hasResearchWords) ? "complex" : "simple"
    }
    
    func scoreIntentConfidence(_ text: String) -> (type: String, confidence: String) {
        let lower = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let actionVerbs = ["starta", "kör", "skapa", "fixa", "implementera", "build", "run", "create", "fix"]
        let questionWords = ["vad", "hur", "när", "varför", "vem", "what", "how", "when", "why", "who"]
        
        if actionVerbs.contains(where: { lower.hasPrefix($0) }) {
            return ("action", "high")
        }
        if questionWords.contains(where: { lower.hasPrefix($0) }) {
            return ("question", "high")
        }
        if text.count < 10 {
            return ("unclear", "low")
        }
        return ("complex", "medium")
    }
    
    func findRecentAnswer(in history: [Message], message: String) -> String? {
        let words = Set(message.lowercased().components(separatedBy: .whitespaces))
        
        for i in stride(from: history.count - 1, through: max(0, history.count - 12), by: -1) {
            let msg = history[i]
            if msg.role == .user {
                let prevWords = Set(msg.content.lowercased().components(separatedBy: .whitespaces))
                let intersection = words.intersection(prevWords)
                let union = words.union(prevWords)
                
                if union.isEmpty { continue }
                let similarity = Double(intersection.count) / Double(union.count)
                
                if similarity >= 0.6 && msg.content.count > 20 {
                    // Find the assistant's response to this message
                    if i + 1 < history.count && history[i + 1].role == .assistant {
                        return "Svarade precis på det här: " + history[i + 1].content.prefix(200)
                    }
                }
            }
        }
        return nil
    }
}
