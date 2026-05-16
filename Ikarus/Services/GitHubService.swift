import Foundation

@MainActor
class GitHubService: ObservableObject {
    static let shared = GitHubService()
    
    private let baseURL = "https://api.github.com"
    static let iso8601: ISO8601DateFormatter = ISO8601DateFormatter()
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
        stopMonitoringBuildStatus()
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
        monitorBuildStatusChanges()
        // Persist to UserDefaults on a background thread to avoid blocking the main actor
        let repoKey = selectedRepoKey
        let branchKey = selectedBranchKey
        let branchValue = updated.selectedBranch
        Task.detached(priority: .utility) {
            if let data = try? JSONEncoder().encode(updated) {
                UserDefaults.standard.set(data, forKey: repoKey)
            }
            UserDefaults.standard.set(branchValue, forKey: branchKey)
        }
    }

    func validateToken() async throws {
        _ = try await githubData(for: apiURL("user"))
    }
    
    func fetchRepos() async throws -> [GitHubRepo] {
        var allRaw: [GitHubRawRepo] = []
        var page = 1
        while true {
            let url = apiURL("user", "repos", queryItems: [
                URLQueryItem(name: "per_page", value: "100"),
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "sort", value: "updated")
            ])
            let data = try await githubData(for: url)
            let pageRaw = try JSONDecoder().decode([GitHubRawRepo].self, from: data)
            allRaw.append(contentsOf: pageRaw)
            if pageRaw.count < 100 { break }
            page += 1
        }

        repos = allRaw.map { repo in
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
        var allBranches: [BranchInfo] = []
        var page = 1
        while true {
            let url = apiURL("repos", repo.fullName, "branches", queryItems: [
                URLQueryItem(name: "per_page", value: "100"),
                URLQueryItem(name: "page", value: String(page))
            ])
            let data = try await githubData(for: url)
            let pageBranches = try JSONDecoder().decode([BranchInfo].self, from: data)
            allBranches.append(contentsOf: pageBranches)
            if pageBranches.count < 100 { break }
            page += 1
        }
        branches = allBranches.map { $0.name }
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
        let files = try await listRepoFiles(ownerRepo: source.fullName, branch: sourceBranch)
        let textFiles = files.filter { GitHubService.isLikelyTextFile($0) }
        let batchLimit = 20
        let copyable = Array(textFiles.prefix(batchLimit))
        let truncatedCount = textFiles.count - copyable.count

        // Build description noting any truncation
        var repoDescription = "Klonad från \(source.fullName)#\(sourceBranch) via Ikarus"
        if truncatedCount > 0 {
            repoDescription += " (\(truncatedCount) fil\(truncatedCount == 1 ? "" : "er") utelämnad\(truncatedCount == 1 ? "" : "es") pga batch-gräns)"
        }

        let target = try await createRepo(
            name: newName,
            isPrivate: isPrivate,
            description: repoDescription
        )

        // Copy files in parallel using withThrowingTaskGroup
        let sourceFullName = source.fullName
        let targetFullName = target.fullName
        let targetDefaultBranch = target.defaultBranch
        try await withThrowingTaskGroup(of: Void.self) { group in
            for path in copyable {
                group.addTask {
                    do {
                        let content = try await self.withFileTimeout(seconds: 10) {
                            try await self.getRepoFileContent(ownerRepo: sourceFullName, path: path, branch: sourceBranch)
                        }
                        try await self.createOrUpdateFile(
                            ownerRepo: targetFullName,
                            path: path,
                            content: content,
                            message: "Clone \(path) from \(sourceFullName)",
                            branch: targetDefaultBranch
                        )
                    } catch {
                        // Skip file on error rather than failing the whole operation
                    }
                }
            }
            // Collect all tasks (errors are swallowed inside each task above)
            for try await _ in group {}
        }

        selectRepo(target, branch: target.defaultBranch)
        return target
    }
    
    func createBranch(named newName: String, from sourceBranch: String) async throws {
        guard let repo = currentRepo else { throw GitHubServiceError.noRepoSelected }
        let cleanName = newName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "-")
        guard !cleanName.isEmpty else { throw GitHubServiceError.invalidRepoName }

        // Resolve the HEAD SHA of the source branch
        let refData = try await githubData(for: apiURL("repos", repo.fullName, "git", "refs", "heads", sourceBranch))
        let sha = try JSONDecoder().decode(GitRefResponse.self, from: refData).object.sha

        // Create the new branch ref
        let url = apiURL("repos", repo.fullName, "git", "refs")
        var request = githubRequest(url: url, method: "POST")
        request.httpBody = try JSONEncoder().encode(CreateRefRequest(ref: "refs/heads/\(cleanName)", sha: sha))
        _ = try await githubData(for: request)

        // Switch active branch to the newly created one
        selectRepo(repo, branch: cleanName)
    }

    func commitAndPush(message: String, files: [String], repoRootPath: String? = nil) async throws {
        guard let repo = currentRepo else { throw GitHubServiceError.noRepoSelected }
        for path in files {
            let url = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let content = try String(contentsOf: url, encoding: .utf8)
            // Derive the relative path from the repo root so directory structure is preserved.
            let relativePath: String
            if let root = repoRootPath {
                let rootURL = URL(fileURLWithPath: root).standardized
                let fileURL = url.standardized
                let rootPath = rootURL.path.hasSuffix("/") ? rootURL.path : rootURL.path + "/"
                if fileURL.path.hasPrefix(rootPath) {
                    relativePath = String(fileURL.path.dropFirst(rootPath.count))
                } else {
                    relativePath = url.lastPathComponent
                }
            } else {
                relativePath = url.lastPathComponent
            }
            try await createOrUpdateFile(
                ownerRepo: repo.fullName,
                path: relativePath,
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
        guard isConfigured else { return .idle }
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
        } catch let error as GitHubServiceError {
            print("[GitHubService] getBuildStatus error: \(error.localizedDescription)")
            return .idle
        } catch {
            return .idle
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
        guard let decoded = Data(base64Encoded: cleaned) else {
            throw GitHubServiceError.invalidContent
        }
        guard let text = String(data: decoded, encoding: .utf8)
                      ?? String(data: decoded, encoding: .isoLatin1) else {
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
        // Rate limit guard: check remaining quota or 403/429 responses
        let remaining = http.value(forHTTPHeaderField: "X-RateLimit-Remaining").flatMap(Int.init) ?? Int.max
        if remaining == 0 || http.statusCode == 429 ||
           (http.statusCode == 403 && remaining == 0) {
            let retryAfter = http.value(forHTTPHeaderField: "Retry-After")
                ?? http.value(forHTTPHeaderField: "X-RateLimit-Reset")
                ?? "okänt"
            throw GitHubServiceError.rateLimited(retryAfter: retryAfter)
        }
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
        var request = URLRequest(url: url, timeoutInterval: 20)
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
        let contextManager = CodeContextManager.shared
        guard let context = contextManager.currentContext else { return }

        // Fetch real build status from GitHub Actions
        let apiStatus = await getBuildStatus()
        let newStatus: CodeContext.BuildStatusEnum
        switch apiStatus {
        case .idle:
            newStatus = .idle
        case .building:
            newStatus = .building
        case .success:
            newStatus = .success
        case .failure:
            newStatus = .failed
        }

        guard context.buildStatus != newStatus else { return }
        contextManager.updateContext(
            branch: context.currentBranch,
            commits: context.recentCommits,
            changedFiles: context.lastChangedFiles,
            buildStatus: newStatus,
            repoPath: context.repoPath
        )
    }

    /// Asynchronously fetches the file tree for the current repo and returns the top N files
    /// most relevant to `prompt`, ranked by a simple scoring heuristic.
    func smartFetchRelevantFiles(for prompt: String, topN: Int = 10) async -> [String] {
        guard let repo = currentRepo else { return [] }
        let branch = selectedBranch ?? repo.defaultBranch
        guard let allFiles = try? await listRepoFiles(ownerRepo: repo.fullName, branch: branch) else {
            return []
        }
        let keywords = prompt.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let scored = allFiles.map { path -> (path: String, score: Int) in
            (path, GitHubService.scoreFile(path, keywords: keywords))
        }
        return scored
            .filter { $0.score > 0 }
            .sorted { $0.score > $1.score }
            .prefix(topN)
            .map(\.path)
    }

    /// Scores a file path against a set of search keywords.
    /// Higher score = more relevant.
    private static func scoreFile(_ path: String, keywords: [String]) -> Int {
        let lower = path.lowercased()
        let ext = (path as NSString).pathExtension.lowercased()
        var score = 0
        // Keyword matches in path components
        for keyword in keywords {
            if lower.contains(keyword) { score += 3 }
        }
        // Boost preferred source extensions
        let sourceExts: Set<String> = ["swift", "kt", "java", "py", "ts", "tsx", "js", "jsx", "go", "rs"]
        if sourceExts.contains(ext) { score += 2 }
        // Boost well-known important files
        let importantNames = ["appdelegate", "scenedelegate", "contentview", "main", "package", "readme", "makefile"]
        let filename = (lower as NSString).lastPathComponent
        if importantNames.contains(where: { filename.contains($0) }) { score += 1 }
        // Penalise lock files, build artefacts, hidden dirs
        let penaltyPrefixes = [".build/", "deriveddata/", "pods/", "node_modules/", ".git/"]
        if penaltyPrefixes.contains(where: { lower.hasPrefix($0) }) { score -= 10 }
        return score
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

private struct GitRefResponse: Decodable {
    struct Object: Decodable { let sha: String }
    let object: Object
}

private struct CreateRefRequest: Encodable {
    let ref: String
    let sha: String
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

    var createdAtDate: Date? { GitHubService.iso8601.date(from: createdAt) }
    var updatedAtDate: Date? { GitHubService.iso8601.date(from: updatedAt) }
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
    case rateLimited(retryAfter: String)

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
        case .rateLimited(let retryAfter):
            return "GitHub rate limit nådd. Försök igen efter: \(retryAfter)."
        }
    }
}
