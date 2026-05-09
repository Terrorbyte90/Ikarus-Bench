import Foundation

// MARK: - SmartAgentRouter
/// Kontext-medveten routing som kombinerar nyckelord, byggestatus och repo-kontext.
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
        let input = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let context = contextManager.currentContext

        // Prioritet 1: Bygget är trasigt — prioritera DEBUG om användaren nämner felet.
        // Undantag: om användaren explicit vill lägga till ny funktionalitet.
        if let context = context, context.buildStatus == .failed {
            let wantsNewFeature = hasNewFeatureKeywords(input)
            if !wantsNewFeature {
                let decision = RoutingDecision(
                    agent: .debug,
                    reasoning: "Bygget är trasigt — prioriterar felsökning",
                    confidence: 0.92
                )
                lastRoutingDecision = decision
                return decision
            }
        }

        // Prioritet 2: Explicit debug-signal (fel, crash, etc.)
        if hasDebugKeywords(input) {
            let decision = RoutingDecision(
                agent: .debug,
                reasoning: "Fel- eller debug-nyckelord detekterat i förfrågan",
                confidence: 0.90
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 3: Arkitektur — antingen explicit fråga eller massiv filförändring
        let archScore = architectureScore(input, context: context)
        if archScore >= 2 {
            let decision = RoutingDecision(
                agent: .architect,
                reasoning: "Arkitektur- eller systemdesign-fråga",
                confidence: min(0.95, 0.75 + Double(archScore) * 0.05)
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 4: Planering
        if hasPlanKeywords(input) {
            let decision = RoutingDecision(
                agent: .plan,
                reasoning: "Planering eller nedbrytning av arbete begärt",
                confidence: 0.88
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 5: Kodimplementation
        if hasCodeKeywords(input) {
            let decision = RoutingDecision(
                agent: .coder,
                reasoning: "Implementation eller kodändring begärd",
                confidence: 0.84
            )
            lastRoutingDecision = decision
            return decision
        }

        // Prioritet 6: Frågor utan stark agentkoppling → CHAT
        if isQuestion(input) {
            let decision = RoutingDecision(
                agent: .chat,
                reasoning: "Konceptfråga utan specifik agent-koppling",
                confidence: 0.72
            )
            lastRoutingDecision = decision
            return decision
        }

        // Fallback: Coder är oftast rätt för kodrelaterade konversationer
        let decision = RoutingDecision(
            agent: .coder,
            reasoning: "Ingen stark matcher — antar koduppgift",
            confidence: 0.55
        )
        lastRoutingDecision = decision
        return decision
    }

    // MARK: - Keyword detection

    private func hasDebugKeywords(_ input: String) -> Bool {
        let lower = input.lowercased()
        let keywords = [
            "fel", "error", "crash", "kraschar", "bug", "buggar", "fungerar inte",
            "hänger sig", "hänger", "freeze", "fryst", "exception", "nil crash",
            "stack trace", "segfault", "build failed", "bygget misslyckas",
            "test fail", "testfel", "regression", "långsam", "memory leak",
            "race condition", "varför inte", "varför fungerar", "går sönder"
        ]
        return keywords.contains { lower.contains($0) }
    }

    private func hasArchKeywords(_ input: String) -> Bool {
        let lower = input.lowercased()
        let keywords = [
            "arkitektur", "architecture", "design", "struktur", "pattern", "mönster",
            "mvvm", "mvc", "clean architecture", "modularisera", "dela upp",
            "diagram", "systemdesign", "skalbar", "dataflöde", "ansvar",
            "boundary", "gräns", "lager", "modul"
        ]
        return keywords.contains { lower.contains($0) }
    }

    private func hasPlanKeywords(_ input: String) -> Bool {
        let lower = input.lowercased()
        let keywords = [
            "plan", "planera", "fas", "faser", "steg", "roadmap", "sprint",
            "lista", "uppgifter", "checklista", "prioritera", "milestone",
            "vad ska", "hur ska vi", "vad behöver", "nästa steg"
        ]
        return keywords.contains { lower.contains($0) }
    }

    private func hasCodeKeywords(_ input: String) -> Bool {
        let lower = input.lowercased()
        let keywords = [
            "skriv", "implementera", "fixa", "ändra", "lägg till", "ta bort",
            "refaktorera", "refactor", "kod", "koden", "funktion", "klass",
            "struct", "swift", "xcode", "patch", "diff", "ui", "vy", "view",
            "service", "api", "skapa", "bygga", "uppdatera"
        ]
        return keywords.contains { lower.contains($0) }
    }

    private func hasNewFeatureKeywords(_ input: String) -> Bool {
        let lower = input.lowercased()
        let keywords = [
            "ny funktion", "ny feature", "implementera ny", "lägg till ny",
            "skapa ny", "bygga ny", "lägga till"
        ]
        return keywords.contains { lower.contains($0) }
    }

    private func isQuestion(_ input: String) -> Bool {
        let lower = input.lowercased()
        return input.contains("?") ||
               lower.hasPrefix("hur ") ||
               lower.hasPrefix("vad ") ||
               lower.hasPrefix("varför ") ||
               lower.hasPrefix("när ") ||
               lower.hasPrefix("vilket ") ||
               lower.hasPrefix("vilken ") ||
               lower.hasPrefix("kan du förklara") ||
               lower.hasPrefix("förklara ")
    }

    /// Beräknar ett kombinerat arkitekturpoäng baserat på nyckelord och kontext.
    private func architectureScore(_ input: String, context: CodeContext?) -> Int {
        var score = 0
        if hasArchKeywords(input) { score += 2 }

        // Många ändrade filer kan signalera strukturellt arbete
        if let ctx = context, ctx.lastChangedFiles.count > 4 {
            score += 1
        }

        return score
    }
}
