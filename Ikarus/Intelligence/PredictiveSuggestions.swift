import Foundation

// MARK: - PredictiveSuggestion
struct PredictiveSuggestion {
    let suggestedAgent: AgentType
    let action: String
    let reasoning: String

    var displayText: String {
        "💡 Nästa: \(action) (med \(suggestedAgent.rawValue))"
    }
}

// MARK: - PredictiveSuggestions
@MainActor
final class PredictiveSuggestions: ObservableObject {
    static let shared = PredictiveSuggestions()

    @Published var suggestion: PredictiveSuggestion?

    private let contextManager = CodeContextManager.shared
    private let conversationMemory = ConversationMemory.shared

    private init() {}

    func generateSuggestion(afterAgent agent: AgentType, withContext context: String) -> PredictiveSuggestion {
        // Baserat på vilken agent som just kördes, föreslå nästa steg

        switch agent {
        case .coder:
            // Efter kod-implementation, föreslå test
            return PredictiveSuggestion(
                suggestedAgent: .debug,
                action: "Testa denna ändring",
                reasoning: "Just lade du till kod - tiden att verifiera att det fungerar"
            )

        case .debug:
            // Efter debugging, föreslå architecture review
            return PredictiveSuggestion(
                suggestedAgent: .architect,
                action: "Reviewa systemdesign",
                reasoning: "Vi fixade buggen - låt oss säkerställa detta inte händer igen"
            )

        case .architect:
            // Efter design, föreslå planering
            return PredictiveSuggestion(
                suggestedAgent: .plan,
                action: "Gör en implementeringsplan",
                reasoning: "Designen är klar - nu behöver vi en plan"
            )

        case .plan:
            // Efter planering, föreslå implementation
            return PredictiveSuggestion(
                suggestedAgent: .coder,
                action: "Börja implementera",
                reasoning: "Planen är klar - dags att koda"
            )

        default:
            return PredictiveSuggestion(
                suggestedAgent: .chat,
                action: "Ställ en fråga",
                reasoning: "Vad behöver du hjälp med nästa?"
            )
        }
    }
}
