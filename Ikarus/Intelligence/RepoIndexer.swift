import Foundation

// MARK: - RepoFile
/// Representerar en indexerad fil från ett GitHub-repo.
struct RepoFile: Identifiable, Codable {
    let id: String          // path
    let path: String
    let name: String
    let purpose: String     // 1-menings beskrivning
    let symbols: [String]   // Publika klasser/structs/funktioner
    let dependencies: [String]
    let language: String
    let sizeBytes: Int
    let lastModified: Date?

    var isSwift:      Bool { language == "Swift" }
    var isDirectory:  Bool { false }
}

// MARK: - RepoIndex
/// Samlad index för ett helt repo.
struct RepoIndex: Codable {
    let repoOwner: String
    let repoName: String
    let indexedAt: Date
    let files: [RepoFile]
    let totalFiles: Int
    let languages: [String: Int]  // Språk → antal filer

    var summary: String {
        "\(repoOwner)/\(repoName) — \(totalFiles) filer, indexerat \(indexedAt.formatted(date: .abbreviated, time: .omitted))"
    }

    /// Söker i index efter relevanta filer baserat på query.
    func search(_ query: String) -> [RepoFile] {
        let lower = query.lowercased()
        return files.filter {
            $0.path.lowercased().contains(lower) ||
            $0.purpose.lowercased().contains(lower) ||
            $0.symbols.contains(where: { $0.lowercased().contains(lower) })
        }
    }

    /// Returnerar de mest relevanta filerna som kontext-sträng för AI.
    func contextString(for query: String, maxFiles: Int = 5) -> String {
        let relevant = search(query).prefix(maxFiles)
        guard !relevant.isEmpty else {
            return "Ingen relevant kontext hittades i repo-indexet."
        }
        return relevant.map { file in
            """
            📄 \(file.path)
            Syfte: \(file.purpose)
            Symboler: \(file.symbols.joined(separator: ", "))
            """
        }.joined(separator: "\n\n")
    }
}

// MARK: - RepoIndexer
/// Indexerar ett GitHub-repo via GitHubService och skapar en sökbar RepoIndex.
@MainActor
final class RepoIndexer: ObservableObject {

    @Published var currentIndex: RepoIndex? = nil
    @Published var isIndexing: Bool = false
    @Published var progress: Double = 0.0  // 0.0 – 1.0
    @Published var errorMessage: String? = nil

    private let githubService: GitHubService
    private let openRouterService: OpenRouterService

    init(githubService: GitHubService, openRouterService: OpenRouterService) {
        self.githubService = githubService
        self.openRouterService = openRouterService
    }

    // MARK: - Indexera repo
    func indexRepo(owner: String, repo: String) async {
        isIndexing = true
        progress = 0.0
        errorMessage = nil
        defer { isIndexing = false }

        do {
            // 1. Hämta fillistan
            let paths = try await githubService.listRepoFiles(owner: owner, repo: repo)
            let swiftPaths = paths.filter { $0.hasSuffix(".swift") }
            let total = Double(swiftPaths.count)
            guard total > 0 else {
                errorMessage = "Inga Swift-filer hittades i \(owner)/\(repo)"
                return
            }

            // 2. Analysera varje fil
            var indexedFiles: [RepoFile] = []
            for (i, path) in swiftPaths.enumerated() {
                if let file = await analyzeFile(path: path, owner: owner, repo: repo) {
                    indexedFiles.append(file)
                }
                progress = Double(i + 1) / total
            }

            // 3. Bygg index
            let langCounts = Dictionary(grouping: indexedFiles, by: { $0.language })
                .mapValues { $0.count }

            currentIndex = RepoIndex(
                repoOwner: owner,
                repoName: repo,
                indexedAt: Date(),
                files: indexedFiles,
                totalFiles: indexedFiles.count,
                languages: langCounts
            )
        } catch {
            errorMessage = "Indexering misslyckades: \(error.localizedDescription)"
        }
    }

    // MARK: - Analysera enskild fil
    private func analyzeFile(path: String, owner: String, repo: String) async -> RepoFile? {
        guard let content = try? await githubService.getRepoFileContent(owner: owner, repo: repo, path: path) else {
            return nil
        }

        // Extrahera symboler lokalt (snabbare än AI för enkel parsing)
        let symbols = extractSymbols(from: content)

        // AI-analys för syfte och beroenden (använder lokal modell)
        let aiAnalysis = await analyzeWithAI(content: content, path: path)

        return RepoFile(
            id: path,
            path: path,
            name: URL(string: path)?.lastPathComponent ?? path,
            purpose: aiAnalysis?.purpose ?? "Okänt syfte",
            symbols: symbols,
            dependencies: aiAnalysis?.dependencies ?? [],
            language: "Swift",
            sizeBytes: content.utf8.count,
            lastModified: nil
        )
    }

    // MARK: - Lokal symbolextrahering (regex-fri, pattern-baserad)
    private func extractSymbols(from content: String) -> [String] {
        var symbols: [String] = []
        let keywords = ["class ", "struct ", "enum ", "func ", "protocol ", "extension ", "actor "]
        let lines = content.components(separatedBy: "\n")
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            for keyword in keywords {
                if trimmed.hasPrefix(keyword) {
                    let rest = trimmed.dropFirst(keyword.count)
                    let name = rest.components(separatedBy: [" ", "(", ":", "<", "{"])
                        .first ?? ""
                    if !name.isEmpty { symbols.append(String(name)) }
                    break
                }
            }
        }
        return symbols
    }

    // MARK: - AI-analys
    private func analyzeWithAI(content: String, path: String) async -> (purpose: String, dependencies: [String])? {
        // Trunkera stora filer
        let truncated = String(content.prefix(2000))
        let messages: [[String: String]] = [
            ["role": "system", "content": SystemPrompts.repoIndex],
            ["role": "user",   "content": "Fil: \(path)\n\n\(truncated)"]
        ]

        guard let response = try? await openRouterService.chatCompletion(
            messages: messages.map { OpenRouterMessage(role: $0["role"]!, content: $0["content"]!) },
            model: "local/qwen1.7b"
        ) else { return nil }

        // Enkel JSON-parsing
        let responseText = response.choices.first?.message.content ?? ""
        guard
            let data = responseText.data(using: String.Encoding.utf8),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let purpose = json["purpose"] as? String
        else { return nil }

        let deps = json["dependencies"] as? [String] ?? []
        return (purpose: purpose, dependencies: deps)
    }

    // MARK: - Rensa index
    func clearIndex() {
        currentIndex = nil
        progress = 0.0
        errorMessage = nil
    }
}
