import Foundation

// MARK: - SmartAgentRouter
@MainActor
final class SmartAgentRouter: ObservableObject {
    static let shared = SmartAgentRouter()

    @Published var lastRoutingDecision: RoutingDecision?

    private let contextManager = CodeContextManager.shared

    private init() {}

    struct RoutingDecision {
        let agent: AgentType
        let reasoning: String
        let confidence: Double // 0.0-1.0
    }

    func smartRoute(for userInput: String) -> RoutingDecision {
        let context = contextManager.currentContext

        // Prioritet 1: Build-status awareness
        if let context = context, context.buildStatus == .failed {
            if hasDebugKeywords(userInput) || !userInput.lowercased().contains("implementera") {
                let decision = RoutingDecision(
                    agent: .debug,
                    reasoning: "Bygget är broten och användaren frågar om fel",
                    confidence: 0.95
                )
                lastRoutingDecision = decision
                return decision
            }
        }

        // Prioritet 2: Arkitektur-context (många filer ändrade)
        if let context = context, context.lastChangedFiles.count > 3 {
            if hasArchKeywords(userInput) {
                let decision = RoutingDecision(
                    agent: .architect,
                    reasoning: "Många filer ändrade + arkitektur-fråga",
                    confidence: 0.85
                )
                lastRoutingDecision = decision
                return decision
            }
        }

        // Prioritet 3: Planering
        if hasPlanKeywords(userInput) {
            let decision = RoutingDecision(
                agent: .plan,
                reasoning: "Användar frågar om plan/steg",
                confidence: 0.90
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 4: Debug om crash/fel-nyckelord
        if hasDebugKeywords(userInput) {
            let decision = RoutingDecision(
                agent: .debug,
                reasoning: "Fel/debug-nyckelord detekterat",
                confidence: 0.88
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 5: Kod-implementation
        if hasCodeKeywords(userInput) {
            let decision = RoutingDecision(
                agent: .coder,
                reasoning: "Kod-implementation-nyckelord",
                confidence: 0.82
            )
            lastRoutingDecision = decision
            return decision
        }

        // Default: Chat för frågor
        if userInput.lowercased().contains("?") {
            let decision = RoutingDecision(
                agent: .chat,
                reasoning: "Fråga utan specifik agent-matcher",
                confidence: 0.70
            )
            lastRoutingDecision = decision
            return decision
        }

        // Fallback: AUTO
        let decision = RoutingDecision(
            agent: .auto,
            reasoning: "Ingen stark matcher, låta AUTO detektera",
            confidence: 0.50
        )
        lastRoutingDecision = decision
        return decision
    }

    private func hasDebugKeywords(_ input: String) -> Bool {
        let keywords = ["fel", "error", "crash", "bug", "fungerar inte", "hänger", "freeze",
                       "exception", "test fail", "långsam", "memory leak", "varför inte"]
        return keywords.contains { input.lowercased().contains($0) }
    }

    private func hasArchKeywords(_ input: String) -> Bool {
        let keywords = ["arkitektur", "design", "struktur", "pattern", "refactor", "modularisera"]
        return keywords.contains { input.lowercased().contains($0) }
    }

    private func hasPlanKeywords(_ input: String) -> Bool {
        let keywords = ["plan", "fas", "steg", "lista", "checklista", "prioritera"]
        return keywords.contains { input.lowercased().contains($0) }
    }

    private func hasCodeKeywords(_ input: String) -> Bool {
        let keywords = ["skriv", "implementera", "fixa", "ändra", "kod", "funktion", "lägg till"]
        return keywords.contains { input.lowercased().contains($0) }
    }
}
