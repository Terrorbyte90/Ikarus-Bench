import Foundation

// MARK: - CodeContext
/// Kapslar in allt som agenter behöver veta om repo-tillståndet.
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
/// Hanterar kod-kontext från GitHub/lokala repos.
/// Persisterar kontexthistorik i UserDefaults för att överleva app-restart.
@MainActor
final class CodeContextManager: ObservableObject {
    static let shared = CodeContextManager()

    @Published var currentContext: CodeContext?
    @Published private(set) var contextHistory: [CodeContext] = []

    private let storageKey = "ikarus_code_context_v1"
    private let maxHistorySize = 20

    private init() {
        loadPersistedContext()
    }

    // MARK: - Uppdatera kontext
    /// Uppdaterar aktuell kontext och lägger till i historiken.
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

        // Rullande historik
        if contextHistory.count > maxHistorySize {
            contextHistory.removeFirst(contextHistory.count - maxHistorySize)
        }

        persistContext()
    }

    // MARK: - Ändringar sedan förra uppdatering
    /// Returnerar filer som tillkommit sedan förra context-snapshot.
    func changesSinceLast() -> [String] {
        guard let current = currentContext,
              contextHistory.count > 1 else { return [] }

        let previous = contextHistory[contextHistory.count - 2]
        let newFiles = Set(current.lastChangedFiles).subtracting(Set(previous.lastChangedFiles))
        return Array(newFiles)
    }

    // MARK: - Kontext-sträng för agent-prompts
    /// Returnerar en kompakt kontext-sträng med repo-info lämplig för systemprompt.
    /// Begränsar antalet commits och filer för att hålla storleken rimlig.
    func contextSummary(maxCommits: Int = 5, maxFiles: Int = 10) -> String {
        guard let ctx = currentContext else { return "" }

        var parts: [String] = []
        parts.append("Branch: \(ctx.currentBranch)")

        if !ctx.recentCommits.isEmpty {
            let commits = ctx.recentCommits.prefix(maxCommits)
                .map { "  • \($0.hash.prefix(7)) \($0.message)" }
                .joined(separator: "\n")
            parts.append("Senaste commits:\n\(commits)")
        }

        if !ctx.lastChangedFiles.isEmpty {
            let files = ctx.lastChangedFiles.prefix(maxFiles)
                .map { "  • \($0)" }
                .joined(separator: "\n")
            parts.append("Ändrade filer:\n\(files)")
        }

        parts.append("Build: \(ctx.buildStatus.rawValue)")

        return parts.joined(separator: "\n")
    }

    // MARK: - Persistens
    /// Persist the latest context snapshot and last 5 history entries.
    private func persistContext() {
        // Spara bara de senaste 5 snapshots för att hålla UserDefaults-storleken rimlig
        let toStore = Array(contextHistory.suffix(5))
        if let data = try? JSONEncoder().encode(toStore) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadPersistedContext() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CodeContext].self, from: data),
              !decoded.isEmpty else { return }

        contextHistory = decoded
        currentContext = decoded.last
    }

    // MARK: - Reset
    func reset() {
        currentContext = nil
        contextHistory = []
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}
