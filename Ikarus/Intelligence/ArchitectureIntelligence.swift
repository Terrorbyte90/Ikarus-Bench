import Foundation

// MARK: - ArchitectureLayer
enum ArchitectureLayer: String {
    case presentation = "Presentation"
    case business = "Business Logic"
    case data = "Data"
    case infrastructure = "Infrastructure"
}

// MARK: - ArchitectureComponent
struct ArchitectureComponent {
    let name: String
    let layer: ArchitectureLayer
    let filePath: String
    let dependencies: [String]
    let purpose: String
    let lastModified: Date

    var isService: Bool { name.contains("Service") || name.contains("Manager") }
    var isView: Bool { name.contains("View") || name.contains("Screen") }
    var isModel: Bool { name.contains("Model") || name.contains("Entity") }
    var isRepository: Bool { name.contains("Repository") || name.contains("Store") }
}

// MARK: - ArchitectureViolation
struct ArchitectureViolation {
    let violationType: String
    let fromComponent: String
    let toComponent: String
    let severity: String
    let suggestion: String
}

// MARK: - ArchitectureIntelligence
@MainActor
final class ArchitectureIntelligence: ObservableObject {
    static let shared = ArchitectureIntelligence()

    @Published var detectedArchitecture: [ArchitectureComponent] = []
    @Published var violations: [ArchitectureViolation] = []
    @Published var architectureHealth: String = "unknown"

    private var learnedPatterns: [String: ArchitectureLayer] = [:]

    private init() {}

    // MARK: - Learn architecture from codebase
    func analyzeArchitecture(from files: [String]) {
        var components: [ArchitectureComponent] = []

        for file in files {
            let name = (file as NSString).lastPathComponent
            let layer = determineLayer(for: name)
            let purpose = extractPurpose(from: name)

            let component = ArchitectureComponent(
                name: name,
                layer: layer,
                filePath: file,
                dependencies: extractDependencies(from: name),
                purpose: purpose,
                lastModified: Date()
            )

            components.append(component)
            learnedPatterns[name] = layer
        }

        detectedArchitecture = components
        detectViolations()
        updateArchitectureHealth()
    }

    // MARK: - Detect pattern from naming
    private func determineLayer(for fileName: String) -> ArchitectureLayer {
        let lower = fileName.lowercased()

        // Check learned patterns first
        if let learned = learnedPatterns[fileName] {
            return learned
        }

        // Service layer
        if lower.contains("service") || lower.contains("manager") || lower.contains("router") {
            return .business
        }

        // Presentation layer
        if lower.contains("view") || lower.contains("screen") || lower.contains("viewmodel") ||
           lower.contains("sheet") || lower.contains("controller") {
            return .presentation
        }

        // Data layer
        if lower.contains("repository") || lower.contains("store") || lower.contains("dao") ||
           lower.contains("model") || lower.contains("entity") || lower.contains("database") {
            return .data
        }

        // Infrastructure layer
        if lower.contains("network") || lower.contains("api") || lower.contains("client") ||
           lower.contains("config") || lower.contains("util") || lower.contains("helper") {
            return .infrastructure
        }

        return .presentation // Default
    }

    private func extractPurpose(from fileName: String) -> String {
        let name = (fileName as NSString).deletingPathExtension

        if name.contains("Service") { return "Business logic service" }
        if name.contains("View") { return "UI presentation" }
        if name.contains("Repository") { return "Data access" }
        if name.contains("Manager") { return "State/resource management" }
        if name.contains("Router") { return "Navigation/routing" }
        if name.contains("Model") { return "Data structure" }
        if name.contains("Controller") { return "Request handling" }

        return "Unknown purpose"
    }

    private func extractDependencies(from fileName: String) -> [String] {
        // Simulerad beroende-extraktion
        var deps: [String] = []

        if fileName.contains("View") {
            deps.append("ViewModel")
            deps.append("Service")
        }
        if fileName.contains("ViewModel") {
            deps.append("Service")
            deps.append("Repository")
        }
        if fileName.contains("Service") {
            deps.append("Repository")
            deps.append("Network")
        }

        return deps
    }

    // MARK: - Detect violations
    private func detectViolations() {
        var newViolations: [ArchitectureViolation] = []

        // Violation 1: View directly accessing Repository (should go through Service)
        for view in detectedArchitecture.filter({ $0.isView }) {
            for repo in detectedArchitecture.filter({ $0.isRepository }) {
                if view.dependencies.contains(repo.name) {
                    newViolations.append(ArchitectureViolation(
                        violationType: "Skipped layer",
                        fromComponent: view.name,
                        toComponent: repo.name,
                        severity: "high",
                        suggestion: "Views ska inte acessa Repository direkt. Använd en Service/ViewModel som mellanhand."
                    ))
                }
            }
        }

        // Violation 2: Service depending on View
        for service in detectedArchitecture.filter({ $0.isService }) {
            for view in detectedArchitecture.filter({ $0.isView }) {
                if service.dependencies.contains(view.name) {
                    newViolations.append(ArchitectureViolation(
                        violationType: "Reverse dependency",
                        fromComponent: service.name,
                        toComponent: view.name,
                        severity: "critical",
                        suggestion: "Services ska aldrig beroende på Views. Det brycker testabilitet och reusability."
                    ))
                }
            }
        }

        // Violation 3: Circular dependencies
        for comp in detectedArchitecture {
            for dep in comp.dependencies {
                if let depComponent = detectedArchitecture.first(where: { $0.name == dep }) {
                    if depComponent.dependencies.contains(comp.name) {
                        newViolations.append(ArchitectureViolation(
                            violationType: "Circular dependency",
                            fromComponent: comp.name,
                            toComponent: dep,
                            severity: "high",
                            suggestion: "Bryt cirkeln genom att extrahera gemensam kod till tredje modul eller omstrukturera beroendena."
                        ))
                    }
                }
            }
        }

        violations = newViolations
    }

    // MARK: - Architecture health score
    private func updateArchitectureHealth() {
        let violationCount = violations.count

        let healthScore = max(0, 100 - (violationCount * 15))

        if healthScore >= 80 {
            architectureHealth = "✅ UTMÄRKT (\(healthScore)%) - Välstrukturerad arkitektur"
        } else if healthScore >= 60 {
            architectureHealth = "⚠️ MEDEL (\(healthScore)%) - Några arkitektur-problem"
        } else if healthScore >= 40 {
            architectureHealth = "🔴 DÅLIG (\(healthScore)%) - Betydande arkitektur-skuld"
        } else {
            architectureHealth = "🚨 KRITISK (\(healthScore)%) - Behöver omstrukturering"
        }
    }

    // MARK: - Suggest architecture improvements
    func suggestArchitectureImprovements() -> [String] {
        var suggestions: [String] = []

        // Suggestion 1: Too many dependencies
        for comp in detectedArchitecture.filter({ $0.dependencies.count > 5 }) {
            suggestions.append("'\(comp.name)' har för många beroenden (\(comp.dependencies.count)). Bryt upp i mindre moduler.")
        }

        // Suggestion 2: Missing layer
        let hasBusinessLayer = detectedArchitecture.contains { $0.layer == .business }
        let hasPresentationLayer = detectedArchitecture.contains { $0.layer == .presentation }
        let hasDataLayer = detectedArchitecture.contains { $0.layer == .data }

        if !hasBusinessLayer {
            suggestions.append("Saknar Business Logic layer. Extrahera logik från Views till Services.")
        }
        if hasPresentationLayer && !hasDataLayer {
            suggestions.append("Saknar Data layer. Överväg att extrahera dataåtkomst till egna typer.")
        }

        // Suggestion 3: Single responsibility
        for comp in detectedArchitecture {
            if comp.name.contains("ViewController") && comp.dependencies.count > 8 {
                suggestions.append("'\(comp.name)' gör för mycket. Dela in i presentationlogik + affärslogik.")
            }
        }

        return suggestions
    }

    func validateProposedChange(fileToModify: String, change: String) -> (isValid: Bool, warnings: [String]) {
        var warnings: [String] = []
        var isValid = true

        guard let component = detectedArchitecture.first(where: { $0.name == fileToModify }) else {
            return (true, []) // Okänd fil
        }

        // Varning: Lägga till View-import i Service
        if component.isService && change.lowercased().contains("view") {
            warnings.append("⚠️ Service importerar View? Det bryter arkitekturen.")
            isValid = false
        }

        // Varning: Lägga till många nya dependencies
        if change.components(separatedBy: "import").count > 5 {
            warnings.append("⚠️ Denna fil får många nya imports. Överväg att dela upp modulen.")
        }

        // OK: View importerar ViewModel/Service
        if component.isView && (change.lowercased().contains("viewmodel") || change.lowercased().contains("service")) {
            // OK
        }

        return (isValid, warnings)
    }
}
