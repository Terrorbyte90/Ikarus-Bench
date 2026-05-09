import Foundation

// MARK: - AgentType
/// Alla tillgängliga Ikarus Code-agenter.
enum AgentType: String, CaseIterable, Codable, Identifiable {
    case auto      = "AUTO"
    case architect = "ARCHITECT"
    case coder     = "CODER"
    case debug     = "DEBUG"
    case plan      = "PLAN"
    case chat      = "CHAT"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var sfSymbol: String {
        switch self {
        case .auto:      return "sparkles"
        case .architect: return "building.columns"
        case .coder:     return "chevron.left.forwardslash.chevron.right"
        case .debug:     return "ant"
        case .plan:      return "list.bullet.clipboard"
        case .chat:      return "bubble.left"
        }
    }

    var defaultModelSlug: String {
        switch self {
        case .auto:      return "qwen/qwen3.6-plus"
        case .architect: return "qwen/qwen3.6-plus"
        case .coder:     return "deepseek/deepseek-v4-flash"
        case .debug:     return "deepseek/deepseek-v4-pro"
        case .plan:      return "qwen/qwen3.6-plus"
        case .chat:      return "openai/gpt-oss-120b"
        }
    }

    var systemPrompt: String {
        SystemPrompts.forAgent(self)
    }
}

// MARK: - RouteDecision
struct RouteDecision {
    let targetAgent: AgentType
    let motivation: String
}

// MARK: - AgentRouter
/// Analyserar användarens input och väljer rätt agent.
@MainActor
final class AgentRouter: ObservableObject {
    static let shared = AgentRouter()

    @Published var activeAgent: AgentType = .auto
    @Published var lastRouteDecision: RouteDecision? = nil

    // MARK: - Keyword-baserad snabbrouting (offline, utan API-anrop)
    func quickRoute(for input: String) -> AgentType {
        let lower = input.lowercased()

        let debugKeywords = [
            "fel", "error", "crash", "kraschar", "bug", "buggar", "fungerar inte",
            "hänger", "häng", "freeze", "exception", "nil crash", "stack trace",
            "segfault", "build failed", "bygget misslyckas", "test fail", "testfel",
            "regression", "långsam", "memory leak", "race condition",
            "varför inte", "goes wrong", "broken"
        ]
        let codeKeywords = [
            "skriv", "implementera", "fixa", "ändra", "kod", "koden", "funktion",
            "klass", "struct", "swift", "xcode", "refactor", "refaktorera",
            "lägg till", "ta bort", "patch", "diff", "ui", "vy", "view",
            "service", "api", "skapa", "bygga", "uppdatera"
        ]
        let archKeywords = [
            "arkitektur", "architecture", "design", "struktur", "pattern", "mönster",
            "mvvm", "mvc", "clean", "modularisera", "dela upp", "diagram",
            "systemdesign", "skalbar", "dataflöde", "ansvar", "boundary",
            "gräns", "lager", "modul"
        ]
        let planKeywords = [
            "plan", "planera", "fas", "faser", "steg", "roadmap", "sprint",
            "lista", "uppgifter", "checklista", "prioritera", "milestone",
            "nästa steg", "vad ska", "hur ska vi"
        ]

        // Debug har högst prioritet — explicit felord trumpar allt annat
        if debugKeywords.contains(where: { lower.contains($0) }) { return .debug }

        // "varför [inte/fel/kraschar]" — typisk debug-fråga
        if lower.contains("varför") && (lower.contains("inte") || lower.contains("fel") || lower.contains("kraschar")) {
            return .debug
        }

        // Arkitektur
        if archKeywords.contains(where: { lower.contains($0) }) { return .architect }

        // Planering
        if planKeywords.contains(where: { lower.contains($0) }) { return .plan }

        // Kod-implementation
        if codeKeywords.contains(where: { lower.contains($0) }) { return .coder }

        // Frågor utan stark agent-signal → CHAT
        if lower.contains("?") ||
           lower.hasPrefix("hur ") ||
           lower.hasPrefix("vad ") ||
           lower.hasPrefix("förklara ") {
            return .chat
        }

        // Default: CODER är vanligast i en kod-kontext
        return .coder
    }

    // MARK: - Parse AI route response
    /// Parsar AUTO-agentens svar: "ROUTE: CODER\nMOTIVERING: ..."
    func parseRouteResponse(_ response: String) -> RouteDecision? {
        let lines = response.components(separatedBy: "\n")
        guard
            let routeLine = lines.first(where: { $0.hasPrefix("ROUTE:") }),
            let motivLine = lines.first(where: { $0.hasPrefix("MOTIVERING:") })
        else { return nil }

        let agentRaw  = routeLine.replacingOccurrences(of: "ROUTE:", with: "").trimmingCharacters(in: .whitespaces)
        let motiv     = motivLine.replacingOccurrences(of: "MOTIVERING:", with: "").trimmingCharacters(in: .whitespaces)

        guard let agent = AgentType(rawValue: agentRaw.uppercased()) else { return nil }
        return RouteDecision(targetAgent: agent, motivation: motiv)
    }

    // MARK: - Set active agent
    func setAgent(_ agent: AgentType) {
        activeAgent = agent
    }
}
