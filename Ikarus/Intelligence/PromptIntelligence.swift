import Foundation

// MARK: - PromptIntelligence
/// Förbättrar och analyserar prompts innan de skickas till AI-modeller.
@MainActor
final class PromptIntelligence: ObservableObject {

    @Published var isEnhancing: Bool = false
    @Published var lastEnhancedPrompt: String? = nil

    // MARK: - Prompt Enhancement
    /// Returnerar en förbättrad version av input-prompten via OpenRouter.
    func enhance(
        _ rawPrompt: String,
        using openRouterService: OpenRouterService
    ) async -> String {
        guard rawPrompt.count > 10 else { return rawPrompt }  // Korta prompts förbättras inte

        isEnhancing = true
        defer { isEnhancing = false }

        let systemPrompt = SystemPrompts.promptEnhancer
        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user",   "content": rawPrompt]
        ]

        do {
            let enhanced = try await openRouterService.sendMessage(
                messages: messages,
                modelSlug: "openai/gpt-oss-120b",  // Snabb modell för enhancement
                stream: false
            )
            lastEnhancedPrompt = enhanced
            return enhanced
        } catch {
            return rawPrompt  // Fallback: returnera original
        }
    }

    // MARK: - Prompt Classification
    /// Klassificerar vad användaren försöker göra — för kontextuell routing.
    func classify(_ input: String) -> PromptCategory {
        let lower = input.lowercased()

        if lower.contains("kod") || lower.contains("swift") || lower.contains("funktion") {
            return .code
        } else if lower.contains("nyheter") || lower.contains("artikel") || lower.contains("senaste") {
            return .news
        } else if lower.contains("minns") || lower.contains("spara") || lower.contains("kom ihåg") {
            return .memory
        } else if lower.count < 30 {
            return .conversational
        } else {
            return .analytical
        }
    }

    // MARK: - Memory Extraction
    /// Extraherar minnesvärdiga fakta från en konversation.
    func extractMemories(
        from messages: [String],
        using openRouterService: OpenRouterService
    ) async -> [MemoryCandidate] {
        let conversation = messages.joined(separator: "\n")
        let systemPrompt = SystemPrompts.memoryExtractor

        let payload: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user",   "content": conversation]
        ]

        do {
            let jsonString = try await openRouterService.sendMessage(
                messages: payload,
                modelSlug: "local/qwen1.7b",
                stream: false
            )
            return parseMemoryCandidates(from: jsonString)
        } catch {
            return []
        }
    }

    // MARK: - Private helpers
    private func parseMemoryCandidates(from json: String) -> [MemoryCandidate] {
        guard
            let data = json.data(using: .utf8),
            let array = try? JSONDecoder().decode([MemoryCandidate].self, from: data)
        else { return [] }
        return array.filter { $0.confidence >= 0.6 }
    }
}

// MARK: - Supporting types
enum PromptCategory {
    case code, news, memory, conversational, analytical
}

struct MemoryCandidate: Codable {
    let memory: String
    let category: String
    let confidence: Double
}
