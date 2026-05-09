import Foundation

// MARK: - ThinkingStepsGenerator
/// Genererar relevanta thinking steps genom att analysera prompten med gpt-oss-120b
@MainActor
final class ThinkingStepsGenerator: ObservableObject {
    static let shared = ThinkingStepsGenerator()

    private let openRouter = OpenRouterService.shared

    private init() {}

    // MARK: - Generate thinking steps for a prompt
    func generateThinkingSteps(for prompt: String, agent: AgentType) async -> [Message.ThinkingStep] {
        let analysisPrompt = buildAnalysisPrompt(prompt: prompt, agent: agent)

        do {
            var thinkingSteps: [Message.ThinkingStep] = []
            var streamedContent = ""

            try await openRouter.streamChatCompletion(
                messages: [
                    OpenRouterMessage(role: "system", content: "Du är en hjälpsam assistent som analyserar användarens kod-relaterade frågor. Svar med exakt 3 korta thinking steps på svenska, varje på en egen rad. Format: '1. [Steg]\n2. [Steg]\n3. [Steg]'"),
                    OpenRouterMessage(role: "user", content: analysisPrompt)
                ],
                model: "openai/gpt-oss-120b",
                temperature: 0.7,
                maxTokens: 150,
                thinking: false,
                onChunk: { chunk in
                    streamedContent += chunk
                },
                onThinkingChunk: { _ in },
                onComplete: { _ in }
            )

            thinkingSteps = parseThinkingSteps(from: streamedContent)
            return thinkingSteps.isEmpty ? defaultThinkingSteps(for: agent) : thinkingSteps
        } catch {
            // Fallback to default steps if generation fails
            return defaultThinkingSteps(for: agent)
        }
    }

    // MARK: - Parse thinking steps from response
    private func parseThinkingSteps(from text: String) -> [Message.ThinkingStep] {
        let lines = text.split(separator: "\n").map(String.init)
        var steps: [Message.ThinkingStep] = []

        for line in lines {
            let cleaned = line.trimmingCharacters(in: CharacterSet(charactersIn: "0123456789. "))
            if !cleaned.isEmpty && steps.count < 3 {
                steps.append(Message.ThinkingStep(
                    title: cleaned,
                    isComplete: false,
                    isAnimating: true
                ))
            }
        }

        return steps
    }

    // MARK: - Default thinking steps based on agent
    private func defaultThinkingSteps(for agent: AgentType) -> [Message.ThinkingStep] {
        switch agent {
        case .coder:
            return [
                Message.ThinkingStep(title: "Analyserar kod-kontext", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Identifierar problem", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Skriver lösning", isComplete: false, isAnimating: false)
            ]
        case .architect:
            return [
                Message.ThinkingStep(title: "Studerar arkitektur", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Identifierar mönster", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Designar förbättring", isComplete: false, isAnimating: false)
            ]
        case .debug:
            return [
                Message.ThinkingStep(title: "Analyserar error", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Spårar rot-orsak", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Föreslår fix", isComplete: false, isAnimating: false)
            ]
        case .plan:
            return [
                Message.ThinkingStep(title: "Förstår krav", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Planerar steg", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Strukturerar plan", isComplete: false, isAnimating: false)
            ]
        case .chat:
            return [
                Message.ThinkingStep(title: "Läser frågan", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Söker svar", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Förbereder svar", isComplete: false, isAnimating: false)
            ]
        case .auto:
            return [
                Message.ThinkingStep(title: "Väljer agent", isComplete: false, isAnimating: true),
                Message.ThinkingStep(title: "Samlar kontext", isComplete: false, isAnimating: false),
                Message.ThinkingStep(title: "Startar analys", isComplete: false, isAnimating: false)
            ]
        }
    }

    // MARK: - Build analysis prompt for gpt-oss-120b
    private func buildAnalysisPrompt(prompt: String, agent: AgentType) -> String {
        let agentDescription = agentContextDescription(for: agent)
        return """
        Användaren frågar: "\(prompt)"

        \(agentDescription)

        Ge 3 korta, fokuserade thinking steps (5-10 ord vardera) som beskriver vad du ska göra:
        1. [Första steget]
        2. [Andra steget]
        3. [Tredje steget]
        """
    }

    private func agentContextDescription(for agent: AgentType) -> String {
        switch agent {
        case .coder: return "Du är en expert-kodare. Fokusera på implementation och kod-kvalitet."
        case .architect: return "Du är en system-arkitekt. Fokusera på design och struktur."
        case .debug: return "Du är en debugger. Fokusera på att hitta och fixa problem."
        case .plan: return "Du är en planeringssexpert. Fokusera på att bryta ned och planera arbete."
        case .chat: return "Du är en hjälpsam assistent. Fokusera på att svara tydligt."
        case .auto: return "Du väljer automatiskt rätt expert för uppgiften."
        }
    }
}
