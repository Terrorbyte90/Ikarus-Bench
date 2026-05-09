import Foundation

// MARK: - PromptIntelligence
/// Förbättrar och analyserar prompts innan de skickas till AI-modeller.
@MainActor
final class PromptIntelligence: ObservableObject {

    @Published var isEnhancing: Bool = false
    @Published var lastEnhancedPrompt: String? = nil

    // MARK: - Prompt Enhancement (instans-metod, används av äldre call-sites)
    /// Returnerar en förbättrad version av input-prompten via OpenRouter.
    func enhance(
        _ rawPrompt: String,
        using openRouterService: OpenRouterService
    ) async -> String {
        guard rawPrompt.count > 10 else { return rawPrompt }

        isEnhancing = true
        defer { isEnhancing = false }

        let messages = [
            OpenRouterMessage(role: "system", content: "Du är Ikarus Prompt Intelligence. Optimera prompts snabbt, exakt och osynligt."),
            OpenRouterMessage(role: "user", content: rawPrompt)
        ]

        do {
            let response = try await openRouterService.chatCompletion(
                messages: messages,
                model: "openai/gpt-oss-120b",
                temperature: 0.7
            )
            let enhanced = response.choices.first?.message.content ?? rawPrompt
            lastEnhancedPrompt = enhanced
            return enhanced
        } catch {
            return rawPrompt
        }
    }

    // MARK: - Statisk prompt-förbättring med adaptiv timeout
    /// Förbättrar en prompt med en adaptiv timeout.
    /// Om gpt-oss-120b svarar snabbt (t.ex. 500ms) returneras svaret direkt utan att vänta på timeout.
    /// Klassificerar prompten först (non-isolated classify via PromptIntelligence instance) och använder klassificeringen för att styra förbättringen.
    nonisolated static func enhancePrompt(_ rawPrompt: String, context: String = "") async -> String {
        guard rawPrompt.trimmingCharacters(in: .whitespacesAndNewlines).count > 10,
              await OpenRouterService.shared.isConfigured else { return rawPrompt }

        // Klassificera prompten för att informera enhancements
        let category = await MainActor.run { PromptIntelligence().classify(rawPrompt) }
        let categoryHint: String
        switch category {
        case .code:
            categoryHint = "Prompten handlar om kod. Lägg till teknisk precision: språk, ramverk, filnamn om relevant."
        case .memory:
            categoryHint = "Prompten rör minne eller sparad information. Förtydliga vad som ska sparas eller sökas."
        case .news:
            categoryHint = "Prompten rör nyheter eller artiklar. Förtydliga ämne, tidsperiod och källpreferens."
        case .conversational:
            categoryHint = "Prompten är konversationell. Håll tonen naturlig och undvik överkomplicering."
        case .analytical:
            categoryHint = "Prompten kräver analys. Förtydliga vad som ska analyseras och vilket djup som önskas."
        }

        let contextBlock = context.isEmpty ? "" : "\n\nRelevant sparad kontext:\n\(context.prefix(1500))"
        let prompt = """
        Förbättra användarens prompt så att den blir tydligare för modellen, utan att ändra intentionen eller lägga till fakta.
        Behåll användarens språk. Returnera endast den förbättrade prompten, ingen förklaring.
        Kategori-ledtråd: \(categoryHint)
        \(contextBlock)

        Prompt:
        \(rawPrompt)
        """

        // Adaptiv timeout: 2.0s – långsam modell kan behöva tid,
        // men firstResult returnerar direkt när svaret kommer.
        let enhanced = await firstResult(timeoutNanoseconds: 2_000_000_000) {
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

        if let enhanced, !enhanced.isEmpty, enhanced.count < max(rawPrompt.count * 4, 2400) {
            return enhanced
        }
        return rawPrompt
    }

    // MARK: - Thinking labels
    nonisolated static func thinkingLabels(for rawPrompt: String) async -> [String] {
        let fallback = quickThinkingLabels(for: rawPrompt)
        // Skip API call for very short prompts — not enough signal for meaningful labels
        guard rawPrompt.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 else { return fallback }
        guard await OpenRouterService.shared.isConfigured else { return fallback }

        let prompt = """
        Användarens prompt:
        \(rawPrompt)

        Skapa exakt tre korta svenska statusfraser, 1-2 ord per rad, som passar vad appen gör innan svaret visas.
        Exempel: Tolkar minnen, Läser kontext, Förbättrar prompt.
        Returnera bara tre rader.
        """

        let raw = await firstResult(timeoutNanoseconds: 1_200_000_000) {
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
            let lines = raw
                .components(separatedBy: .newlines)
                // Ta bort ledande punkt-/nummer-prefix (t.ex. "1. ", "- ", "• ")
                .map { $0.replacingOccurrences(of: #"^[\-\d\.\)\•\s]+"#, with: "", options: .regularExpression) }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .prefix(3)

            // Enforcar max 2 ord per label
            let cleaned = lines.map { label -> String in
                let words = label.split(separator: " ")
                return words.prefix(2).joined(separator: " ")
            }
            .filter { !$0.isEmpty }

            if cleaned.count == 3 { return cleaned }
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

    // MARK: - firstResult helper
    /// Kör operation och en timeout parallellt. Returnerar första icke-nil-resultat.
    /// Avbryter den andra Task:en omedelbart när ett resultat hittats — inga läckor.
    nonisolated private static func firstResult<T: Sendable>(
        timeoutNanoseconds: UInt64,
        operation: @escaping @Sendable () async throws -> T?
    ) async -> T? {
        await withTaskGroup(of: T?.self) { group in
            group.addTask {
                do {
                    return try await operation()
                } catch {
                    return nil
                }
            }
            group.addTask {
                do {
                    try await Task.sleep(nanoseconds: timeoutNanoseconds)
                } catch {
                    // Task avbruten av cancelAll — normalt, ignorera
                }
                return nil
            }

            // Ta första icke-nil resultat och avbryt resten
            for await result in group {
                if let value = result {
                    group.cancelAll()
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
        guard !messages.isEmpty, openRouterService.isConfigured else { return [] }

        let conversation = messages.joined(separator: "\n")

        let payload = [
            OpenRouterMessage(role: "system", content: SystemPrompts.memoryExtractor),
            OpenRouterMessage(role: "user", content: conversation)
        ]

        do {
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
        guard let start = json.firstIndex(of: "["),
              let end = json.lastIndex(of: "]"),
              start <= end else { return [] }
        let jsonSlice = String(json[start...end])
        guard let data = jsonSlice.data(using: .utf8),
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
