import Foundation

@MainActor
class RepoIndexer: ObservableObject {
    static let shared = RepoIndexer()

    @Published var isIndexing: Bool = false
    @Published var lastSnapshot: RepoSnapshot?
    @Published var indexingProgress: Double = 0.0

    private init() {}

    // MARK: - Public API

    func indexRepo(owner: String, repo: String, branch: String) async throws -> RepoSnapshot {
        isIndexing = true
        indexingProgress = 0.0
        defer { isIndexing = false }

        let files = try await GitHubService.shared.listAllFiles(owner: owner, repo: repo, branch: branch)
        indexingProgress = 0.4

        let commits = try await GitHubService.shared.recentCommits(owner: owner, repo: repo, branch: branch, count: 5)
        indexingProgress = 0.6

        let branches = try await GitHubService.shared.listBranches(owner: owner, repo: repo)
        indexingProgress = 0.8

        let fileMetas = files.map { path in
            RepoSnapshot.RepoFileMeta(
                path: path,
                size: 0,
                language: Self.inferLanguage(from: path)
            )
        }

        let stackSummary = Self.inferStack(from: files)

        let snapshot = RepoSnapshot(
            root: "\(owner)/\(repo)",
            branches: branches.map { RepoSnapshot.BranchInfo(name: $0, head: "") },
            files: fileMetas,
            stackSummary: stackSummary,
            lastCommits: commits,
            dirty: false
        )

        indexingProgress = 1.0
        lastSnapshot = snapshot
        return snapshot
    }

    // MARK: - Local helpers

    private static func inferLanguage(from path: String) -> String? {
        let ext = (path as NSString).pathExtension.lowercased()
        switch ext {
        case "swift": return "Swift"
        case "py": return "Python"
        case "js", "jsx": return "JavaScript"
        case "ts", "tsx": return "TypeScript"
        case "kt": return "Kotlin"
        case "java": return "Java"
        case "rs": return "Rust"
        case "go": return "Go"
        case "rb": return "Ruby"
        case "md": return "Markdown"
        case "json": return "JSON"
        case "yaml", "yml": return "YAML"
        default: return nil
        }
    }

    private static func inferStack(from paths: [String]) -> String {
        var langs: [String: Int] = [:]
        for path in paths {
            if let lang = inferLanguage(from: path) {
                langs[lang, default: 0] += 1
            }
        }
        let sorted = langs.sorted { $0.value > $1.value }.prefix(3).map { $0.key }
        let hasXcode = paths.contains { $0.hasSuffix(".xcodeproj") || $0.hasSuffix(".xcworkspace") }
        var parts = sorted
        if hasXcode { parts.insert("Xcode", at: 0) }
        return parts.joined(separator: ", ")
    }

    // MARK: - Summarise for prompts

    func summaryForPrompt(_ snapshot: RepoSnapshot) -> String {
        let topFiles = snapshot.files.prefix(20).map(\.path).joined(separator: "\n")
        let commits = snapshot.lastCommits.map { "• \($0.message) (\($0.date))" }.joined(separator: "\n")
        return """
        Repo: \(snapshot.root)
        Stack: \(snapshot.stackSummary)
        Branches: \(snapshot.branches.map(\.name).joined(separator: ", "))

        Recent files (top 20):
        \(topFiles)

        Recent commits:
        \(commits)
        """
    }
}
