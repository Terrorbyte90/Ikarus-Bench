import Foundation

// MARK: - ThinkingStepsGenerator
/// Genererar kontextrelevanta thinking steps via gpt-oss-120b med timeout-skydd.
@MainActor
final class ThinkingStepsGenerator: ObservableObject {
    static let shared = ThinkingStepsGenerator()

    private let openRouter = OpenRouterService.shared
    private let timeoutSeconds: Double = 6.0

    private init() {}

    // MARK: - Generera thinking steps för en prompt

    func generateThinkingSteps(for prompt: String, agent: AgentType) async -> [Message.ThinkingStep] {
        // Returnera snabbt med default om inga API-nycklar konfigurerade
        guard openRouter.isConfigured else {
            return defaultThinkingSteps(for: agent)
        }

        let analysisPrompt = buildAnalysisPrompt(prompt: prompt, agent: agent)

        do {
            var streamedContent = ""

            // Kör med timeout — thinking steps är best-effort, inte kritiska
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask { [weak self] in
                    guard let self else { return }
                    try await self.openRouter.streamChatCompletion(
                        messages: [
                            OpenRouterMessage(
                                role: "system",
                                content: """
                                Svara med exakt 3 korta thinking steps på svenska. \
                                Varje step ska vara 5-10 ord och beskriva ett konkret analyssteg. \
                                Format:
                                1. [Steg ett]
                                2. [Steg två]
                                3. [Steg tre]
                                Inga förklaringar, inga kommentarer — bara de tre raderna.
                                """
                            ),
                            OpenRouterMessage(role: "user", content: analysisPrompt)
                        ],
                        model: "openai/gpt-oss-120b",
                        temperature: 0.4,
                        maxTokens: 120,
                        thinking: false,
                        onChunk: { chunk in
                            streamedContent += chunk
                        },
                        onThinkingChunk: { _ in },
                        onComplete: { _ in }
                    )
                }

                group.addTask {
                    try await Task.sleep(nanoseconds: UInt64(self.timeoutSeconds * 1_000_000_000))
                    throw ThinkingStepsError.timeout
                }

                // Vänta på första task som slutförs (OK) eller kastar (timeout/fel)
                do {
                    try await group.next()
                    group.cancelAll()
                } catch {
                    group.cancelAll()
                    throw error
                }
            }

            let steps = parseThinkingSteps(from: streamedContent)
            return steps.isEmpty ? defaultThinkingSteps(for: agent) : steps

        } catch {
            // Timeout eller nätverksfel — använd smarta defaults
            return defaultThinkingSteps(for: agent)
        }
    }

    // MARK: - Parsning av thinking steps

    private func parseThinkingSteps(from text: String) -> [Message.ThinkingStep] {
        let lines = text.components(separatedBy: .newlines)
        var steps: [Message.ThinkingStep] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            guard steps.count < 3 else { break }

            // Ta bort numrering: "1. ", "2. " etc.
            let cleaned: String
            if trimmed.count >= 3,
               let firstChar = trimmed.first, firstChar.isNumber,
               trimmed.dropFirst().hasPrefix(". ") {
                cleaned = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else if trimmed.count >= 2,
                      let firstChar = trimmed.first, firstChar.isNumber,
                      trimmed.dropFirst().hasPrefix(".") {
                cleaned = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            } else {
                cleaned = trimmed
            }

            // Skippa rader som inte ser ut som steps
            guard cleaned.count >= 4 else { continue }

            steps.append(Message.ThinkingStep(
                title: cleaned,
                isComplete: false,
                isAnimating: steps.isEmpty // Bara första är animerande
            ))
        }

        return steps
    }

    // MARK: - Smarta defaults per agent och kontext

    private func defaultThinkingSteps(for agent: AgentType) -> [Message.ThinkingStep] {
        switch agent {
        case .coder:
            return [
                Message.ThinkingStep(title: "Läser kod och förstår kontexten", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Identifierar vad som ska ändras", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Skriver implementation", isComplete: false, isAnimating: false)
            ]
        case .architect:
            return [
                Message.ThinkingStep(title: "Kartlägger systemets nuläge", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Identifierar mönster och gränser", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Utformar arkitekturförslag", isComplete: false, isAnimating: false)
            ]
        case .debug:
            return [
                Message.ThinkingStep(title: "Analyserar felbeskrivning och stack trace", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Spårar rotorsaken i koden", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Föreslår konkret fix", isComplete: false, isAnimating: false)
            ]
        case .plan:
            return [
                Message.ThinkingStep(title: "Förstår mål och begränsningar", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Bryter ned i hanterbara steg", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Prioriterar och strukturerar planen", isComplete: false, isAnimating: false)
            ]
        case .chat:
            return [
                Message.ThinkingStep(title: "Förstår frågan och dess kontext", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Hämtar relevant kunskap", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Formulerar klart svar", isComplete: false, isAnimating: false)
            ]
        case .auto:
            return [
                Message.ThinkingStep(title: "Bedömer vad uppgiften kräver", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Väljer rätt specialist", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Samlar repo-kontext", isComplete: false, isAnimating: false)
            ]
        }
    }

    // MARK: - Bygg analyseprompt för gpt-oss-120b

    private func buildAnalysisPrompt(prompt: String, agent: AgentType) -> String {
        let agentDescription = agentContextDescription(for: agent)
        let shortPrompt = String(prompt.prefix(200))
        return """
        Uppgift: "\(shortPrompt)"

        \(agentDescription)

        Beskriv de 3 viktigaste analysstegen du tar för att lösa detta.
        """
    }

    private func agentContextDescription(for agent: AgentType) -> String {
        switch agent {
        case .coder:     return "Du är en iOS/Swift-specialist som ska implementera eller ändra kod."
        case .architect: return "Du är en systemarkitekt som analyserar och designar lösningar."
        case .debug:     return "Du är en debugger som hittar och fixar fel i kod."
        case .plan:      return "Du är en teknisk projektledare som planerar och bryter ned arbete."
        case .chat:      return "Du är en kodmentor som förklarar och svarar på frågor."
        case .auto:      return "Du väljer rätt expert och analyserar uppgiften."
        }
    }
}

// MARK: - Error types

private enum ThinkingStepsError: Error {
    case timeout
}
