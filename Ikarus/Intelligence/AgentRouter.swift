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

        let debugKeywords   = ["fel", "error", "crash", "bug", "fungerar inte", "hänger", "häng", "freeze", "exception", "nil", "stack trace", "segfault", "warning", "compile", "build failed", "test fail", "regression", "långsam", "seg", "memory leak", "race"]
        let codeKeywords    = ["skriv", "implementera", "fixa", "ändra", "kod", "funktion", "klass", "struct", "swift", "xcode", "refactor", "lägg till", "ta bort", "patch", "diff", "ui", "vy", "view", "service", "api"]
        let archKeywords    = ["arkitektur", "design", "struktur", "pattern", "mvvm", "clean", "modularisera", "diagram", "systemdesign", "skalbar", "dataflöde", "ansvar", "boundary"]
        let planKeywords    = ["plan", "planera", "fas", "steg", "roadmap", "sprint", "lista", "uppgifter", "checklista", "prioritera", "milestone"]

        if lower.contains("?") && !codeKeywords.contains(where: { lower.contains($0) }) && !debugKeywords.contains(where: { lower.contains($0) }) {
            return .chat
        }

        if debugKeywords.contains(where: { lower.contains($0) })   { return .debug }
        if lower.contains("varför") && (lower.contains("inte") || lower.contains("fel")) { return .debug }
        if archKeywords.contains(where: { lower.contains($0) })    { return .architect }
        if planKeywords.contains(where: { lower.contains($0) })    { return .plan }
        if codeKeywords.contains(where: { lower.contains($0) })    { return .coder }
        return .chat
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
