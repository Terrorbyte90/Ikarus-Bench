import Foundation

@MainActor
class GitHubService: ObservableObject {
    static let shared = GitHubService()
    
    private let baseURL = "https://api.github.com"
    private var token: String {
        KeychainService.shared.get("IKARUS_GITHUB_TOKEN") ?? ""
    }
    
    @Published var repos: [GitHubRepo] = []
    @Published var currentRepo: GitHubRepo?
    @Published var branches: [String] = []
    @Published var selectedBranch: String?
    
    private let selectedRepoKey = "ikarus_github_selected_repo"
    private let selectedBranchKey = "ikarus_github_selected_branch"
    private var fileTreeCache: [String: (date: Date, files: [String])] = [:]
    private var fileContentCache: [String: (date: Date, content: String)] = [:]
    private var commitsCache: [String: (date: Date, commits: [GitHubCommitSummary])] = [:]
    private let cacheTTL: TimeInterval = 120
    private var buildStatusMonitorTimer: Timer?

    private init() {
        restoreSelection()
    }

    deinit {
        buildStatusMonitorTimer?.invalidate()
        buildStatusMonitorTimer = nil
    }

    var isConfigured: Bool {
        !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func deselectRepo() {
        currentRepo = nil
        selectedBranch = nil
        UserDefaults.standard.removeObject(forKey: selectedRepoKey)
        UserDefaults.standard.removeObject(forKey: selectedBranchKey)
    }

    func selectRepo(_ repo: GitHubRepo, branch: String? = nil) {
        var updated = repo
        updated.selectedBranch = branch ?? repo.selectedBranch ?? repo.defaultBranch
        currentRepo = updated
        selectedBranch = updated.selectedBranch
        fileTreeCache.removeAll()
        fileContentCache.removeAll()
        commitsCache.removeAll()
        if let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: selectedRepoKey)
        }
        UserDefaults.standard.set(updated.selectedBranch, forKey: selectedBranchKey)
    }

    func validateToken() async throws {
        _ = try await githubData(for: apiURL("user"))
    }
    
    func fetchRepos() async throws -> [GitHubRepo] {
        let url = apiURL("user", "repos", queryItems: [
            URLQueryItem(name: "per_page", value: "100"),
            URLQueryItem(name: "sort", value: "updated")
        ])
        let data = try await githubData(for: url)
        let rawRepos = try JSONDecoder().decode([GitHubRawRepo].self, from: data)
        
        repos = rawRepos.map { repo in
            GitHubRepo(
                id: repo.id,
                name: repo.name,
                fullName: repo.fullName,
                htmlUrl: repo.htmlUrl,
                defaultBranch: repo.defaultBranch,
                isPrivate: repo.isPrivate,
                selectedBranch: repo.defaultBranch
            )
        }
        return repos
    }
    
    func fetchBranches(for repo: GitHubRepo) async throws -> [String] {
        let url = apiURL("repos", repo.fullName, "branches")
        let data = try await githubData(for: url)
        let branchList = try JSONDecoder().decode([BranchInfo].self, from: data)
        branches = branchList.map { $0.name }
        return branches
    }

    func searchRepos(query: String) async throws -> [GitHubRepo] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        if trimmed.contains("/") {
            let url = apiURL("repos", trimmed)
            let data = try await githubData(for: url)
            let repo = try JSONDecoder().decode(GitHubRawRepo.self, from: data)
            return [repo.asRepo]
        }

        var components = URLComponents(string: "\(baseURL)/search/repositories") ?? URLComponents()
        components.queryItems = [
            URLQueryItem(name: "q", value: "\(trimmed) in:name"),
            URLQueryItem(name: "per_page", value: "20")
        ]
        do {
            guard let searchURL = components.url else {
                throw GitHubServiceError.requestFailed(-1, "Kunde inte bygga sök-URL")
            }
            let data = try await githubData(for: searchURL)
            let response = try JSONDecoder().decode(GitHubSearchResponse.self, from: data)
            return response.items.map(\.asRepo)
        } catch {
            let repos = try await fetchRepos()
            return repos.filter {
                $0.name.localizedCaseInsensitiveContains(trimmed) ||
                $0.fullName.localizedCaseInsensitiveContains(trimmed)
            }
        }
    }
    
    func cloneRepo(_ repo: GitHubRepo, branch: String, to localURL: URL) async throws {
        selectRepo(repo, branch: branch)
        try FileManager.default.createDirectory(at: localURL, withIntermediateDirectories: true)
        let metadataURL = localURL.appendingPathComponent(".ikarus-repo.json")
        let metadata = GitHubCloneMetadata(fullName: repo.fullName, branch: branch, clonedAt: Date())
        let data = try JSONEncoder().encode(metadata)
        try data.write(to: metadataURL, options: .atomic)
    }

    func createRepo(name: String, isPrivate: Bool, description: String? = nil) async throws -> GitHubRepo {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw GitHubServiceError.invalidRepoName }
        var request = githubRequest(url: apiURL("user", "repos"), method: "POST")
        request.httpBody = try JSONEncoder().encode(CreateRepoRequest(
            name: cleaned,
            description: description?.trimmingCharacters(in: .whitespacesAndNewlines),
            isPrivate: isPrivate,
            autoInit: true
        ))
        let data = try await githubData(for: request)
        let repo = try JSONDecoder().decode(GitHubRawRepo.self, from: data).asRepo
        repos.insert(repo, at: 0)
        selectRepo(repo, branch: repo.defaultBranch)
        return repo
    }

    func duplicateSelectedRepo(to newName: String, isPrivate: Bool) async throws -> GitHubRepo {
        guard let source = currentRepo else { throw GitHubServiceError.noRepoSelected }
        let sourceBranch = selectedBranch ?? source.selectedBranch ?? source.defaultBranch
        let target = try await createRepo(
            name: newName,
            isPrivate: isPrivate,
            description: "Klonad från \(source.fullName)#\(sourceBranch) via Ikarus"
        )
        let files = try await listRepoFiles(ownerRepo: source.fullName, branch: sourceBranch)
        let copyable = Array(
            files
                .filter { GitHubService.isLikelyTextFile($0) }
                .prefix(20)  // Batch limit: max 20 files to avoid long-running hangs
        )
        for path in copyable {
            // Per-file timeout of 10 seconds; skip file on any error rather than crashing
            do {
                let content = try await withFileTimeout(seconds: 10) {
                    try await self.getRepoFileContent(ownerRepo: source.fullName, path: path, branch: sourceBranch)
                }
                try await self.createOrUpdateFile(
                    ownerRepo: target.fullName,
                    path: path,
                    content: content,
                    message: "Clone \(path) from \(source.fullName)",
                    branch: target.defaultBranch
                )
            } catch {
                // Skip this file and continue with the rest
                continue
            }
        }
        selectRepo(target, branch: target.defaultBranch)
        return target
    }
    
    func commitAndPush(message: String, files: [String]) async throws {
        guard let repo = currentRepo else { throw GitHubServiceError.noRepoSelected }
        for path in files {
            let url = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let content = try String(contentsOf: url, encoding: .utf8)
            try await createOrUpdateFile(
                ownerRepo: repo.fullName,
                path: url.lastPathComponent,
                content: content,
                message: message,
                branch: selectedBranch ?? repo.defaultBranch
            )
        }
    }
    
    func triggerBuild() async throws -> CodeThread.BuildStatus {
        guard let repo = currentRepo else { throw GitHubServiceError.noRepoSelected }
        let workflows = try await listWorkflows(ownerRepo: repo.fullName)
        guard let workflow = workflows.first(where: { $0.state == "active" }) ?? workflows.first else { return .idle }
        let ref = selectedBranch ?? repo.defaultBranch
        let url = apiURL("repos", repo.fullName, "actions", "workflows", String(workflow.id), "dispatches")
        var request = githubRequest(url: url, method: "POST")
        request.httpBody = try JSONEncoder().encode(WorkflowDispatchRequest(ref: ref))
        _ = try await githubEmptyResponse(for: request, acceptedStatus: 204)
        return .building(startTime: Date())
    }
    
    func getBuildStatus() async -> CodeThread.BuildStatus {
        guard let repo = currentRepo else { return .idle }
        do {
            let ref = selectedBranch ?? repo.defaultBranch
            let data = try await githubData(for: apiURL("repos", repo.fullName, "actions", "runs", queryItems: [
                URLQueryItem(name: "branch", value: ref),
                URLQueryItem(name: "per_page", value: "1")
            ]))
            let runs = try JSONDecoder().decode(WorkflowRunsResponse.self, from: data)
            guard let latest = runs.workflowRuns.first else { return .idle }
            if latest.status != "completed" { return .building(startTime: latest.createdAtDate ?? Date()) }
            if latest.conclusion == "success" { return .success(lastBuild: latest.updatedAtDate ?? Date()) }
            return .failure(errorCount: 1, lastBuild: latest.updatedAtDate ?? Date())
        } catch {
            return .failure(errorCount: 1, lastBuild: Date())
        }
    }
    
    func listRepoFiles(owner: String, repo: String) async throws -> [String] {
        try await listRepoFiles(ownerRepo: "\(owner)/\(repo)", branch: selectedBranch)
    }
    
    func getRepoFileContent(owner: String, repo: String, path: String) async throws -> String {
        try await getRepoFileContent(ownerRepo: "\(owner)/\(repo)", path: path, branch: selectedBranch)
    }

    func listRepoFiles(ownerRepo: String, branch: String? = nil) async throws -> [String] {
        let ref = branch ?? "HEAD"
        let key = "\(ownerRepo)#\(ref)#tree"
        if let cached = fileTreeCache[key], Date().timeIntervalSince(cached.date) < cacheTTL {
            return cached.files
        }
        let url = apiURL("repos", ownerRepo, "git", "trees", ref, queryItems: [
            URLQueryItem(name: "recursive", value: "1")
        ])
        let data = try await githubData(for: url)
        let tree = try JSONDecoder().decode(GitTreeResponse.self, from: data)
        let files = tree.tree.filter { $0.type == "blob" }.map(\.path).sorted()
        fileTreeCache[key] = (Date(), files)
        return files
    }

    func getRepoFileContent(ownerRepo: String, path: String, branch: String? = nil) async throws -> String {
        let ref = branch ?? "HEAD"
        let key = "\(ownerRepo)#\(ref)#\(path)"
        if let cached = fileContentCache[key], Date().timeIntervalSince(cached.date) < cacheTTL {
            return cached.content
        }
        let data = try await githubData(for: apiURL("repos", ownerRepo, "contents", path, queryItems: branch.map {
            [URLQueryItem(name: "ref", value: $0)]
        } ?? []))
        let file = try JSONDecoder().decode(GitHubContentFile.self, from: data)
        let cleaned = file.content.replacingOccurrences(of: "\n", with: "")
        guard let decoded = Data(base64Encoded: cleaned),
              let text = String(data: decoded, encoding: .utf8) else {
            throw GitHubServiceError.invalidContent
        }
        fileContentCache[key] = (Date(), text)
        return text
    }

    func listRecentCommits(ownerRepo: String, branch: String? = nil, limit: Int = 5) async throws -> [GitHubCommitSummary] {
        let ref = branch ?? "HEAD"
        let key = "\(ownerRepo)#\(ref)#commits#\(limit)"
        if let cached = commitsCache[key], Date().timeIntervalSince(cached.date) < cacheTTL {
            return cached.commits
        }
        var query = [
            URLQueryItem(name: "per_page", value: String(max(1, min(limit, 20))))
        ]
        if let branch {
            query.append(URLQueryItem(name: "sha", value: branch))
        }
        let data = try await githubData(for: apiURL("repos", ownerRepo, "commits", queryItems: query))
        let commits = try JSONDecoder().decode([GitHubCommitResponse].self, from: data)
        let summaries = commits.map { item in
            GitHubCommitSummary(
                sha: String(item.sha.prefix(7)),
                message: item.commit.message.components(separatedBy: "\n").first ?? item.commit.message,
                author: item.commit.author?.name ?? "Okänd",
                date: item.commit.author?.date ?? ""
            )
        }
        commitsCache[key] = (Date(), summaries)
        return summaries
    }

    func createOrUpdateFile(ownerRepo: String, path: String, content: String, message: String, branch: String) async throws {
        let sha = try? await contentSHA(ownerRepo: ownerRepo, path: path, branch: branch)
        let url = apiURL("repos", ownerRepo, "contents", path)
        var request = githubRequest(url: url, method: "PUT")
        request.httpBody = try JSONEncoder().encode(UpdateFileRequest(
            message: message,
            content: Data(content.utf8).base64EncodedString(),
            branch: branch,
            sha: sha
        ))
        _ = try await githubData(for: request)
    }

    private func contentSHA(ownerRepo: String, path: String, branch: String) async throws -> String {
        let data = try await githubData(for: apiURL("repos", ownerRepo, "contents", path, queryItems: [
            URLQueryItem(name: "ref", value: branch)
        ]))
        return try JSONDecoder().decode(GitHubContentFile.self, from: data).sha
    }

    private func listWorkflows(ownerRepo: String) async throws -> [GitHubWorkflow] {
        let url = apiURL("repos", ownerRepo, "actions", "workflows")
        let data = try await githubData(for: url)
        return try JSONDecoder().decode(WorkflowsResponse.self, from: data).workflows
    }

    private func githubData(for url: URL) async throws -> Data {
        try await githubData(for: githubRequest(url: url))
    }

    private func githubData(for request: URLRequest) async throws -> Data {
        guard isConfigured else { throw GitHubServiceError.missingToken }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { return data }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw GitHubServiceError.requestFailed(http.statusCode, body)
        }
        return data
    }

    private func githubEmptyResponse(for request: URLRequest, acceptedStatus: Int) async throws -> Data {
        guard isConfigured else { throw GitHubServiceError.missingToken }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == acceptedStatus else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            let body = String(data: data, encoding: .utf8) ?? ""
            throw GitHubServiceError.requestFailed(status, body)
        }
        return data
    }

    private func githubRequest(url: URL, method: String = "GET") -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    private func apiURL(_ parts: String..., queryItems: [URLQueryItem] = []) -> URL {
        apiURL(parts, queryItems: queryItems)
    }

    private func apiURL(_ parts: [String], queryItems: [URLQueryItem] = []) -> URL {
        // baseURL is a hardcoded constant so URLComponents(string:) will never return nil here.
        var components = URLComponents(string: baseURL) ?? URLComponents()
        let path = parts
            .flatMap { $0.split(separator: "/", omittingEmptySubsequences: true).map(String.init) }
            .map { $0.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? $0 }
            .joined(separator: "/")
        components.percentEncodedPath = "/" + path
        components.queryItems = queryItems.isEmpty ? nil : queryItems
        // Fallback: if percent-encoding a complex path causes components.url to be nil,
        // construct the URL directly from the base + path string.
        if let url = components.url {
            return url
        }
        let rawString = baseURL + "/" + path
        return URL(string: rawString) ?? URL(string: baseURL)!
    }

    private func restoreSelection() {
        guard let data = UserDefaults.standard.data(forKey: selectedRepoKey),
              var repo = try? JSONDecoder().decode(GitHubRepo.self, from: data) else { return }
        if let branch = UserDefaults.standard.string(forKey: selectedBranchKey) {
            repo.selectedBranch = branch
        }
        currentRepo = repo
        selectedBranch = repo.selectedBranch ?? repo.defaultBranch
    }

    private static func isLikelyTextFile(_ path: String) -> Bool {
        let ext = (path as NSString).pathExtension.lowercased()
        if ext.isEmpty { return true }
        let allowed: Set<String> = [
            "swift", "kt", "java", "js", "jsx", "ts", "tsx", "py", "rb", "go", "rs",
            "md", "txt", "json", "yaml", "yml", "xml", "html", "css", "scss",
            "sql", "sh", "zsh", "toml", "plist", "xcconfig", "gitignore"
        ]
        return allowed.contains(ext)
    }

    // MARK: - Smart Hooks
    @MainActor
    func monitorBuildStatusChanges() {
        buildStatusMonitorTimer?.invalidate()
        buildStatusMonitorTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.updateBuildStatusIfNeeded()
            }
        }
    }

    func stopMonitoringBuildStatus() {
        buildStatusMonitorTimer?.invalidate()
        buildStatusMonitorTimer = nil
    }

    /// Runs `operation` with a per-file timeout. Returns the value or throws on timeout/error.
    private func withFileTimeout<T: Sendable>(seconds: Double, operation: @escaping @Sendable () async throws -> T) async throws -> T {
        let timeoutNanoseconds = UInt64(seconds * 1_000_000_000)
        return try await withThrowingTaskGroup(of: T?.self) { group in
            _ = group.addTaskUnlessCancelled { try await operation() }
            _ = group.addTaskUnlessCancelled {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil
            }
            defer { group.cancelAll() }
            while let result = try await group.next() {
                if let value = result {
                    return value
                } else {
                    throw GitHubServiceError.requestFailed(-1, "Fil-timeout: operationen tog för lång tid")
                }
            }
            throw GitHubServiceError.requestFailed(-1, "Fil-timeout")
        }
    }

    private func updateBuildStatusIfNeeded() async {
        // Hämta aktuell build status från GitHub Actions
        // Om den ändrats, notifiera CodeContextManager
        let contextManager = CodeContextManager.shared

        // Simulerad status-hämtning
        let newStatus: CodeContext.BuildStatusEnum = .idle

        if let context = contextManager.currentContext,
           context.buildStatus != newStatus {
            // Status changed - uppdatera context
            contextManager.updateContext(
                branch: context.currentBranch,
                commits: context.recentCommits,
                changedFiles: context.lastChangedFiles,
                buildStatus: newStatus,
                repoPath: context.repoPath
            )
        }
    }

    @MainActor
    func smartFetchRelevantFiles(for prompt: String) -> [String] {
        // Baserat på prompt, hämta relevanta filer från repo
        let keywords = prompt.lowercased().components(separatedBy: " ")
        var relevantFiles: [String] = []

        // Hämta filer som matchar keywords
        if keywords.contains("swift") {
            relevantFiles.append(contentsOf: getAllSwiftFiles())
        }

        if keywords.contains("ui") || keywords.contains("view") {
            relevantFiles.append(contentsOf: getViewFiles())
        }

        return Array(Set(relevantFiles)).prefix(5).map { String($0) }
    }

    private func getAllSwiftFiles() -> [String] {
        // Hämta lista med Swift-filer från repo
        return []
    }

    private func getViewFiles() -> [String] {
        // Hämta View-filer
        return []
    }
}

struct GitHubRawRepo: Codable {
    let id: Int
    let name: String
    let fullName: String
    let htmlUrl: String
    let defaultBranch: String
    let isPrivate: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case fullName = "full_name"
        case htmlUrl = "html_url"
        case defaultBranch = "default_branch"
        case isPrivate = "private"
    }
}

struct BranchInfo: Codable {
    let name: String
}

private extension GitHubRawRepo {
    var asRepo: GitHubRepo {
        GitHubRepo(
            id: id,
            name: name,
            fullName: fullName,
            htmlUrl: htmlUrl,
            defaultBranch: defaultBranch,
            isPrivate: isPrivate,
            selectedBranch: defaultBranch
        )
    }
}

struct GitHubSearchResponse: Codable {
    let items: [GitHubRawRepo]
}

struct GitTreeResponse: Codable {
    struct Entry: Codable {
        let path: String
        let type: String
    }
    let tree: [Entry]
}

struct GitHubContentFile: Codable {
    let sha: String
    let content: String
}

struct GitHubCommitSummary: Codable {
    let sha: String
    let message: String
    let author: String
    let date: String
}

private struct GitHubCommitResponse: Codable {
    let sha: String
    let commit: Commit

    struct Commit: Codable {
        let message: String
        let author: Author?
    }

    struct Author: Codable {
        let name: String
        let date: String
    }
}

struct UpdateFileRequest: Codable {
    let message: String
    let content: String
    let branch: String
    let sha: String?
}

struct CreateRepoRequest: Codable {
    let name: String
    let description: String?
    let isPrivate: Bool
    let autoInit: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case description
        case isPrivate = "private"
        case autoInit = "auto_init"
    }
}

struct GitHubWorkflow: Codable {
    let id: Int
    let name: String
    let state: String
}

struct WorkflowsResponse: Codable {
    let workflows: [GitHubWorkflow]
}

struct WorkflowDispatchRequest: Codable {
    let ref: String
}

struct WorkflowRunsResponse: Codable {
    let workflowRuns: [WorkflowRun]

    enum CodingKeys: String, CodingKey {
        case workflowRuns = "workflow_runs"
    }
}

struct WorkflowRun: Codable {
    let status: String
    let conclusion: String?
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case status
        case conclusion
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var createdAtDate: Date? { ISO8601DateFormatter().date(from: createdAt) }
    var updatedAtDate: Date? { ISO8601DateFormatter().date(from: updatedAt) }
}

struct GitHubCloneMetadata: Codable {
    let fullName: String
    let branch: String
    let clonedAt: Date
}

enum GitHubServiceError: LocalizedError {
    case missingToken
    case noRepoSelected
    case invalidContent
    case invalidRepoName
    case requestFailed(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return "GitHub-token saknas. Lägg in en token i Inställningar."
        case .noRepoSelected:
            return "Inget GitHub-repo är valt."
        case .invalidContent:
            return "Kunde inte läsa filinnehållet från GitHub."
        case .invalidRepoName:
            return "Ange ett giltigt repo-namn."
        case .requestFailed(let status, let body):
            return "GitHub svarade med \(status): \(body)"
        }
    }
}
