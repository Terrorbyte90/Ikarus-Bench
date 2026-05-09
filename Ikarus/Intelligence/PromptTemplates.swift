import Foundation

// MARK: - PromptTemplate
struct PromptTemplate {
    let title: String
    let icon: String
    let prompt: String
    let category: Category

    enum Category: String {
        case debug, test, refactor, optimize, document, architecture
    }
}

// MARK: - PromptTemplateService
@MainActor
final class PromptTemplateService: ObservableObject {
    static let shared = PromptTemplateService()

    @Published var suggestedTemplates: [PromptTemplate] = []

    private init() {}

    // MARK: - Get suggestions based on repository context
    func suggestTemplates(for context: String?, agentType: AgentType) -> [PromptTemplate] {
        let allTemplates = getAllTemplates()

        // Filter based on agent type
        let agentFiltered = allTemplates.filter { template in
            switch agentType {
            case .coder: return [.debug, .test, .refactor].contains(template.category)
            case .architect: return [.architecture, .refactor].contains(template.category)
            case .debug: return template.category == .debug
            case .plan: return [.document, .architecture].contains(template.category)
            case .chat: return true
            case .auto: return true
            }
        }

        // Further filter by context if provided
        if let context = context, !context.isEmpty {
            let contextKeywords = Set(context.lowercased().components(separatedBy: .whitespaces))
            return agentFiltered.sorted { a, b in
                let scoreA = contextKeywordScore(a.prompt, keywords: contextKeywords)
                let scoreB = contextKeywordScore(b.prompt, keywords: contextKeywords)
                return scoreA > scoreB
            }
        }

        return Array(agentFiltered.prefix(3))
    }

    // MARK: - All available templates
    private func getAllTemplates() -> [PromptTemplate] {
        [
            // Debug templates
            PromptTemplate(
                title: "Debug Swift Error",
                icon: "🐛",
                prompt: "Analysera detta Swift-fel och föreslå en fix:\n",
                category: .debug
            ),
            PromptTemplate(
                title: "Find Memory Leaks",
                icon: "💾",
                prompt: "Hitta potential memory leaks i denna kod. Fokusera på retain cycles och strong references:",
                category: .debug
            ),
            PromptTemplate(
                title: "Performance Issue",
                icon: "⚡",
                prompt: "Denna kod är långsam. Analysera performance och föreslå optimeringar:",
                category: .optimize
            ),

            // Testing templates
            PromptTemplate(
                title: "Write Unit Tests",
                icon: "✅",
                prompt: "Skriv comprehensive unit tests för denna funktion:\n",
                category: .test
            ),
            PromptTemplate(
                title: "Add UI Tests",
                icon: "🧪",
                prompt: "Skriv XCUITests för denna SwiftUI-view:\n",
                category: .test
            ),

            // Refactoring templates
            PromptTemplate(
                title: "Refactor Code",
                icon: "🔄",
                prompt: "Refaktorera denna kod för bättre readability och maintainability:\n",
                category: .refactor
            ),
            PromptTemplate(
                title: "Extract Method",
                icon: "📦",
                prompt: "Denna funktion är för stor. Dela upp den i mindre, reusable metoder:\n",
                category: .refactor
            ),
            PromptTemplate(
                title: "Remove Duplication",
                icon: "🔀",
                prompt: "Denna kod har duplicering. Abstrahera och DRY-ifiera:\n",
                category: .refactor
            ),

            // Documentation templates
            PromptTemplate(
                title: "Document Code",
                icon: "📝",
                prompt: "Skriv comprehensive documentation och comments för denna kod:\n",
                category: .document
            ),
            PromptTemplate(
                title: "Explain Architecture",
                icon: "🏗️",
                prompt: "Förklara arkitekturen och design decisions i denna modul:\n",
                category: .architecture
            ),

            // Architecture templates
            PromptTemplate(
                title: "Design Pattern",
                icon: "🎨",
                prompt: "Denna kod skulle dra nytta av ett design pattern. Vilken föreslår du?\n",
                category: .architecture
            ),
            PromptTemplate(
                title: "Improve Architecture",
                icon: "📐",
                prompt: "Analysera arkitekturen och föreslå förbättringar:\n",
                category: .architecture
            ),
        ]
    }

    // MARK: - Helper: calculate context relevance score
    private func contextKeywordScore(_ text: String, keywords: Set<String>) -> Int {
        var score = 0
        for keyword in keywords {
            if text.lowercased().contains(keyword) {
                score += 1
            }
        }
        return score
    }
}
