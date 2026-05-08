import Foundation

// MARK: - QualityIssue
struct QualityIssue {
    let type: IssueType
    let severity: Severity
    let description: String
    let suggestion: String

    enum IssueType {
        case forceUnwrap
        case memoryLeak
        case performanceProblem
        case securityConcern
        case styleViolation
    }

    enum Severity: String {
        case low, medium, high, critical
    }
}

// MARK: - CodeQualityGate
@MainActor
final class CodeQualityGate: ObservableObject {
    static let shared = CodeQualityGate()

    @Published var detectedIssues: [QualityIssue] = []

    private init() {}

    func analyzeCode(_ content: String, filePath: String) -> [QualityIssue] {
        var issues: [QualityIssue] = []

        // Detektera force unwraps
        if content.contains("!") {
            let forceUnwrapCount = content.components(separatedBy: "!").count - 1
            if forceUnwrapCount > 2 {
                issues.append(QualityIssue(
                    type: .forceUnwrap,
                    severity: .high,
                    description: "Hittat \(forceUnwrapCount) force unwraps",
                    suggestion: "Använd guard let eller if let istället för !"
                ))
            }
        }

        // Detektera potential memory leaks (self utan [weak self])
        if content.contains("self.") && content.contains("{ self") && !content.contains("[weak self]") {
            issues.append(QualityIssue(
                type: .memoryLeak,
                severity: .high,
                description: "Möjlig retain cycle - self used i closure utan [weak self]",
                suggestion: "Lägg till [weak self] i closures som refererar till self"
            ))
        }

        // Detektera performance-problem
        if content.contains("onAppear") && content.contains("for ") {
            issues.append(QualityIssue(
                type: .performanceProblem,
                severity: .medium,
                description: "Loopar i onAppear kan frysa UI",
                suggestion: "Flytta tungt arbete till Task.detached eller background thread"
            ))
        }

        detectedIssues = issues
        return issues
    }
}
