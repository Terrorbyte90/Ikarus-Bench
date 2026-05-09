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

    nonisolated static func enhancePrompt(_ rawPrompt: String, context: String = "") async -> String {
        guard rawPrompt.trimmingCharacters(in: .whitespacesAndNewlines).count > 10,
              await OpenRouterService.shared.isConfigured else { return rawPrompt }
        let contextBlock = context.isEmpty ? "" : "\n\nRelevant sparad kontext:\n\(context.prefix(1500))"
        let prompt = """
        Förbättra användarens prompt så att den blir tydligare för modellen, utan att ändra intentionen eller lägga till fakta.
        Behåll användarens språk. Returnera endast den förbättrade prompten, ingen förklaring.
        \(contextBlock)

        Prompt:
        \(rawPrompt)
        """
        let enhanced = await firstResult(timeoutNanoseconds: 1_350_000_000) {
            let response = try await OpenRouterService.shared.chatCompletion(
                    messages: [
                        OpenRouterMessage(role: "system", content: "Du är Ikarus Prompt Intelligence. Optimera prompts snabbt, exakt och osynligt."),
                        OpenRouterMessage(role: "user", content: prompt)
                    ],
                    model: "openai/gpt-oss-120b",
                    temperature: 0.2,
                    maxTokens: 500
                )
            return response.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let enhanced {
            guard !enhanced.isEmpty, enhanced.count < max(rawPrompt.count * 4, 2400) else { return rawPrompt }
            return enhanced
        }
        return rawPrompt
    }

    nonisolated static func thinkingLabels(for rawPrompt: String) async -> [String] {
        let fallback = quickThinkingLabels(for: rawPrompt)
        guard await OpenRouterService.shared.isConfigured else { return fallback }
        let prompt = """
        Användarens prompt:
        \(rawPrompt)

        Skapa exakt tre korta svenska statusfraser, 1-2 ord per rad, som passar vad appen gör innan svaret visas.
        Exempel: Tolkar minnen, Läser kontext, Förbättrar prompt.
        Returnera bara tre rader.
        """
        let raw = await firstResult(timeoutNanoseconds: 1_000_000_000) {
            let response = try await OpenRouterService.shared.chatCompletion(
                messages: [
                    OpenRouterMessage(role: "system", content: "Du skapar korta premium-statusar för en AI-app. Aldrig längre än två ord per rad."),
                    OpenRouterMessage(role: "user", content: prompt)
                ],
                model: "openai/gpt-oss-120b",
                temperature: 0.4,
                maxTokens: 40
            )
            return response.choices.first?.message.content
        }
        if let raw {
            let labels = raw
                .components(separatedBy: .newlines)
                .map { $0.replacingOccurrences(of: #"^[\-\d\.\)\s]+"#, with: "", options: .regularExpression) }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .prefix(3)
            let cleaned = labels.map { String($0.split(separator: " ").prefix(2).joined(separator: " ")) }
            return cleaned.count == 3 ? cleaned : fallback
        }
        return fallback
    }

    nonisolated static func quickThinkingLabels(for rawPrompt: String) -> [String] {
        let lower = rawPrompt.lowercased()
        if lower.contains("github") || lower.contains("repo") || lower.contains("kod") || lower.contains("swift") {
            return ["Läser projekt", "Tolkar kod", "Planerar svar"]
        }
        if lower.contains("kom ihåg") || lower.contains("minns") || lower.contains("minne") {
            return ["Tolkar minne", "Sparar kontext", "Formar svar"]
        }
        return ["Läser kontext", "Förbättrar prompt", "Tänker klart"]
    }

    nonisolated private static func firstResult<T>(
        timeoutNanoseconds: UInt64,
        operation: @escaping @Sendable () async throws -> T?
    ) async -> T? {
        await withThrowingTaskGroup(of: T?.self) { group in
            group.addTask {
                do {
                    return try await operation()
                } catch {
                    return nil
                }
            }
            group.addTask {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil
            }
            defer { group.cancelAll() }
            while let result = try? await group.next() {
                if let value = result {
                    return value
                }
            }
            return nil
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
        guard !messages.isEmpty, await openRouterService.isConfigured else { return [] }

        let conversation = messages.joined(separator: "\n")
        let systemPrompt = SystemPrompts.memoryExtractor

        let payload = [
            OpenRouterMessage(role: "system", content: systemPrompt),
            OpenRouterMessage(role: "user", content: conversation)
        ]

        do {
            // Use fast API model instead of local model for reliable extraction
            let response = try await openRouterService.chatCompletion(
                messages: payload,
                model: "openai/gpt-oss-120b",
                temperature: 0.3,
                maxTokens: 800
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
