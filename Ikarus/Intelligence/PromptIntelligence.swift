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
        let messages = [
            OpenRouterMessage(role: "system", content: systemPrompt),
            OpenRouterMessage(role: "user", content: rawPrompt)
        ]

        do {
            let response = try await openRouterService.chatCompletion(
                messages: messages,
                model: "openai/gpt-oss-120b",  // Snabb modell för enhancement
                temperature: 0.7
            )
            let enhanced = response.choices.first?.message.content ?? rawPrompt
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

        let payload = [
            OpenRouterMessage(role: "system", content: systemPrompt),
            OpenRouterMessage(role: "user", content: conversation)
        ]

        do {
            let response = try await openRouterService.chatCompletion(
                messages: payload,
                model: "local/qwen1.7b",
                temperature: 0.7
            )
            let jsonString = response.choices.first?.message.content ?? ""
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
