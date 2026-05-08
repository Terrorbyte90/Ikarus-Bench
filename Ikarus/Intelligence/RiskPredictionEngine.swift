import Foundation

// MARK: - RiskFactor
struct RiskFactor {
    let factor: String
    let severity: Severity
    let likelihood: Double // 0.0-1.0
    let impact: String
    let mitigation: String

    enum Severity: String {
        case low, medium, high, critical
    }

    var riskScore: Double {
        likelihood * Double(severityScore())
    }

    private func severityScore() -> Double {
        switch severity {
        case .low: return 1.0
        case .medium: return 3.0
        case .high: return 5.0
        case .critical: return 10.0
        }
    }
}

// MARK: - RiskAssessment
struct RiskAssessment {
    let overallRisk: String // low, medium, high, critical
    let factors: [RiskFactor]
    let affectedSystems: [String]
    let recommendation: String
    let estimatedImpact: String

    var avgRiskScore: Double {
        guard !factors.isEmpty else { return 0 }
        return factors.map { $0.riskScore }.reduce(0, +) / Double(factors.count)
    }
}

// MARK: - RiskPredictionEngine
@MainActor
final class RiskPredictionEngine: ObservableObject {
    static let shared = RiskPredictionEngine()

    @Published var lastRiskAssessment: RiskAssessment?
    @Published var riskHistory: [RiskAssessment] = []

    private let dependencyAnalyzer = CodeDependencyAnalyzer.shared
    private let contextManager = CodeContextManager.shared

    private init() {}

    func assessRisk(for prompt: String, changedFiles: [String]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var affectedSystems: [String] = []

        // Risk 1: Många filer påverkade
        if changedFiles.count > 5 {
            factors.append(RiskFactor(
                factor: "Stora ändringar",
                severity: .high,
                likelihood: 0.9,
                impact: "\(changedFiles.count) filer påverkade",
                mitigation: "Dela ändringar i mindre commits. Testa väl mellan varje steg."
            ))
            affectedSystems.append("Multi-file refactor")
        }

        // Risk 2: Kritiska filer ändras
        let criticalFiles = ["Service", "Manager", "Router", "Coordinator"]
        let isCritical = changedFiles.contains { file in
            criticalFiles.contains { critical in file.contains(critical) }
        }
        if isCritical {
            factors.append(RiskFactor(
                factor: "Kritiska systemfiler",
                severity: .critical,
                likelihood: 0.95,
                impact: "Kan påverka hela systemet",
                mitigation: "Kör full testsuite. Kontrollera alla dependents."
            ))
            affectedSystems.append("Core system")
        }

        // Risk 3: API/Public interface ändringar
        if prompt.lowercased().contains("api") || prompt.lowercased().contains("interface") {
            factors.append(RiskFactor(
                factor: "Public interface ändring",
                severity: .high,
                likelihood: 0.85,
                impact: "Kan bryta alla consumers",
                mitigation: "Versioning, deprecation warnings, migration guide."
            ))
            affectedSystems.append("Public API")
        }

        // Risk 4: Memory-relaterad kod
        if prompt.lowercased().contains("memory") || prompt.lowercased().contains("leak") {
            factors.append(RiskFactor(
                factor: "Memory-kritisk ändring",
                severity: .high,
                likelihood: 0.8,
                impact: "Potentiell memory leak eller crash",
                mitigation: "Instruments.app profiling. Leak detection. Code review."
            ))
            affectedSystems.append("Memory management")
        }

        // Risk 5: Concurrency-relaterad kod
        if prompt.lowercased().contains("async") || prompt.lowercased().contains("thread") ||
           prompt.lowercased().contains("concurrent") {
            factors.append(RiskFactor(
                factor: "Concurrency-komplexitet",
                severity: .high,
                likelihood: 0.75,
                impact: "Race conditions, deadlocks, threading issues",
                mitigation: "MainActor isolation. Thread-safe primitives. TSan testing."
            ))
            affectedSystems.append("Concurrency")
        }

        // Risk 6: Build-state awareness
        if let context = contextManager.currentContext, context.buildStatus == .failed {
            factors.append(RiskFactor(
                factor: "Build redan bruten",
                severity: .medium,
                likelihood: 0.7,
                impact: "Svårt att isolera nya vs gamla problem",
                mitigation: "Fixa build först. Sedan gör denna ändring isolerad."
            ))
            affectedSystems.append("Build system")
        }

        // Beräkna övergripande risk
        let avgScore = factors.isEmpty ? 0 : factors.map { $0.riskScore }.reduce(0, +) / Double(factors.count)
        let overallRisk: String
        switch avgScore {
        case 0..<2: overallRisk = "low"
        case 2..<5: overallRisk = "medium"
        case 5..<8: overallRisk = "high"
        default: overallRisk = "critical"
        }

        let recommendation: String
        switch overallRisk {
        case "low": recommendation = "Grönt ljus - Fortsätt med implementering"
        case "medium": recommendation = "Gula flaggor - Testa väl och ha code review"
        case "high": recommendation = "Rött ljus - Förbered fallback-plan och omfattande testing"
        case "critical": recommendation = "🚨 MYCKET HÖGT RISK - Revisa arkitektur innan implementation"
        default: recommendation = "Unknown risk"
        }

        let estimatedImpact = """
        Påverkade system: \(affectedSystems.joined(separator: ", "))
        Testning behövs på: \(testingAreasNeeded(for: changedFiles))
        """

        let assessment = RiskAssessment(
            overallRisk: overallRisk,
            factors: factors,
            affectedSystems: affectedSystems,
            recommendation: recommendation,
            estimatedImpact: estimatedImpact
        )

        lastRiskAssessment = assessment
        riskHistory.append(assessment)
        return assessment
    }

    private func testingAreasNeeded(for files: [String]) -> String {
        var areas: [String] = []

        for file in files {
            if file.contains("View") { areas.append("UI layout") }
            if file.contains("Service") { areas.append("API/network") }
            if file.contains("Manager") { areas.append("State management") }
            if file.contains("Router") { areas.append("Navigation") }
            if file.contains("Model") { areas.append("Data integrity") }
        }

        return areas.isEmpty ? "Generell regression" : areas.joined(separator: ", ")
    }

    func getRiskTrend() -> String {
        guard riskHistory.count > 2 else { return "Ingen trend ännu" }

        let recent = Array(riskHistory.suffix(5))
        let avgRecentScore = recent.map { $0.avgRiskScore }.reduce(0, +) / Double(recent.count)
        let older = Array(riskHistory.dropLast(5).suffix(5))
        let avgOlderScore = older.isEmpty ? 0 : older.map { $0.avgRiskScore }.reduce(0, +) / Double(older.count)

        if avgRecentScore > avgOlderScore * 1.2 {
            return "⚠️ RISK TREND UPP - Vi gör högre-risk ändringar"
        } else if avgRecentScore < avgOlderScore * 0.8 {
            return "✅ TREND DN - Vi gör säkrare ändringar"
        } else {
            return "➡️ STABIL - Risk-nivå är konsistent"
        }
    }
}
