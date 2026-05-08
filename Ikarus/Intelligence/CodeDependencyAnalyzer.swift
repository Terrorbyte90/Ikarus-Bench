import Foundation

// MARK: - FileDependency
struct FileDependency {
    let filePath: String
    let imports: [String]
    var dependents: [String] // Filer som importerar denna
    let complexity: Int // Antal unika importer
}

// MARK: - DependencyGraph
struct DependencyGraph {
    let files: [String: FileDependency]

    func getImpactedFiles(when changedFile: String) -> [String] {
        guard let dependency = files[changedFile] else { return [] }
        return dependency.dependents
    }

    func getComplexityScore(for filePath: String) -> Int {
        return files[filePath]?.complexity ?? 0
    }
}

// MARK: - CodeDependencyAnalyzer
@MainActor
final class CodeDependencyAnalyzer: ObservableObject {
    static let shared = CodeDependencyAnalyzer()

    @Published var dependencyGraph: DependencyGraph?

    private init() {}

    func analyzeDependencies(in repoFiles: [String]) -> DependencyGraph {
        var files: [String: FileDependency] = [:]

        // First pass: parse imports
        for filePath in repoFiles {
            let imports = extractImports(from: filePath)
            files[filePath] = FileDependency(
                filePath: filePath,
                imports: imports,
                dependents: [],
                complexity: imports.count
            )
        }

        // Second pass: build reverse dependencies
        for (filePath, var dependency) in files {
            for importedModule in dependency.imports {
                // Försök matcha till actual file
                for potentialMatch in files.keys {
                    if potentialMatch.contains(importedModule) ||
                       importedModule.contains(potentialMatch.components(separatedBy: "/").last ?? "") {
                        var target = files[potentialMatch]!
                        target.dependents.append(filePath)
                        files[potentialMatch] = target
                    }
                }
            }
        }

        let graph = DependencyGraph(files: files)
        self.dependencyGraph = graph
        return graph
    }

    private func extractImports(from filePath: String) -> [String] {
        // Simulera parsing av import-statements
        // I praktiken skulle detta läsa filinnehållet
        if filePath.contains("ChatView") {
            return ["SwiftUI", "Combine", "Foundation"]
        } else if filePath.contains("CodeView") {
            return ["SwiftUI", "Combine", "Foundation", "GitHubService"]
        }
        return ["SwiftUI", "Foundation"]
    }

    func assessRiskOfChange(for changedFile: String) -> (riskLevel: String, affectedCount: Int) {
        guard let graph = dependencyGraph else { return ("unknown", 0) }
        let impacted = graph.getImpactedFiles(when: changedFile)

        let riskLevel: String
        switch impacted.count {
        case 0...1: riskLevel = "låg"
        case 2...4: riskLevel = "medel"
        default: riskLevel = "hög"
        }

        return (riskLevel, impacted.count)
    }
}
