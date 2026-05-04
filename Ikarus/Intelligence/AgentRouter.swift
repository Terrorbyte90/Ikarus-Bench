import Foundation

@MainActor
class AgentRouter: ObservableObject {
    static let shared = AgentRouter()
    
    @Published var currentMode: AgentMode = .auto
    @Published var lastDetectedMode: AgentMode = .auto
    
    private init() {}
    
    func routeMessage(_ text: String) -> AgentMode {
        if currentMode != .auto {
            return currentMode
        }
        
        let lower = text.lowercased()
        
        // Architecture keywords
        let archWords = ["arkitektur", "design", "strukturera", "struktur", "hur ska jag", "bäst praxis", "best practice", "system", "pattern", "mönster"]
        if archWords.contains(where: { lower.contains($0) }) {
            return .architect
        }
        
        // Debug keywords
        let debugWords = ["fel", "bugg", "krasch", "crash", "fungerar inte", "not working", "error", "exception", "debug", "fixa fel"]
        if debugWords.contains(where: { lower.contains($0) }) {
            return .debug
        }
        
        // Plan keywords
        let planWords = ["planera", "plan", "lista", "steg", "vad behövs", "hur börjar jag", "roadmap", "implementation plan"]
        if planWords.contains(where: { lower.contains($0) }) {
            return .plan
        }
        
        // Code keywords
        let codeWords = ["skriv kod", "implementera", "skapa", "build", "code", "funktion", "function", "class", "struct", "kod"]
        if codeWords.contains(where: { lower.contains($0) }) {
            return .coder
        }
        
        // Default to chat for questions
        let questionWords = ["vad är", "hur fungerar", "förklara", "explain", "what is", "how does"]
        if questionWords.contains(where: { lower.hasPrefix($0) }) {
            return .chat
        }
        
        return .coder
    }
    
    func getModelForMode(_ mode: AgentMode) -> String {
        switch mode {
        case .auto: return "qwen3.6-plus"
        case .architect: return "qwen3.6-plus"
        case .coder: return "deepseek-v4-flash"
        case .debug: return "deepseek-v4-pro"
        case .plan: return "qwen3.6-plus"
        case .chat: return "gpt-oss-120b"
        }
    }
    
    func getSystemPrompt(for mode: AgentMode, repoName: String, branch: String) -> String {
        switch mode {
        case .auto:
            return SystemPrompts.coderPrompt(repoName: repoName, branch: branch, openFiles: "", lastCommits: "")
        case .architect:
            return SystemPrompts.architectPrompt(repoName: repoName, branch: branch, stack: "Auto-detected", repoSummary: "")
        case .coder:
            return SystemPrompts.coderPrompt(repoName: repoName, branch: branch, openFiles: "", lastCommits: "")
        case .debug:
            return SystemPrompts.debugPrompt(repoName: repoName, branch: branch, errorLog: "")
        case .plan:
            return SystemPrompts.planPrompt(repoName: repoName, branch: branch, repoSummary: "")
        case .chat:
            return SystemPrompts.chatPrompt(repoName: repoName, branch: branch)
        }
    }
}
