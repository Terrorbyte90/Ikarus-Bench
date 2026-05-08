import Foundation

// MARK: - CodeContext
/// Kapslar in allt som agenter behöver veta om repo-tillståndet
struct CodeContext: Codable {
    var currentBranch: String
    var recentCommits: [GitCommitInfo]
    var lastChangedFiles: [String]
    var buildStatus: BuildStatusEnum
    var repoPath: String?
    var timestamp: Date

    enum BuildStatusEnum: String, Codable {
        case idle, building, success, failed
    }
}

struct GitCommitInfo: Codable {
    let hash: String
    let message: String
    let author: String
    let date: Date
}

// MARK: - CodeContextManager
@MainActor
final class CodeContextManager: ObservableObject {
    static let shared = CodeContextManager()

    @Published var currentContext: CodeContext?
    @Published var contextHistory: [CodeContext] = []

    private init() {}

    // Uppdatera context från GitHub service
    func updateContext(
        branch: String,
        commits: [GitCommitInfo],
        changedFiles: [String],
        buildStatus: CodeContext.BuildStatusEnum,
        repoPath: String?
    ) {
        let newContext = CodeContext(
            currentBranch: branch,
            recentCommits: commits,
            lastChangedFiles: changedFiles,
            buildStatus: buildStatus,
            repoPath: repoPath,
            timestamp: Date()
        )

        currentContext = newContext
        contextHistory.append(newContext)

        // Håll endast senaste 20 context-snapshots
        if contextHistory.count > 20 {
            contextHistory.removeFirst()
        }
    }

    // Hämta förändringar sedan senast
    func changesSinceLast() -> [String] {
        guard let current = currentContext,
              contextHistory.count > 1 else { return [] }

        let previous = contextHistory[contextHistory.count - 2]
        let newFiles = Set(current.lastChangedFiles).subtracting(Set(previous.lastChangedFiles))
        return Array(newFiles)
    }

    // För testing
    func reset() {
        currentContext = nil
        contextHistory = []
    }
}
