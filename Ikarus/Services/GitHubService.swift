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
    
    private init() {}
    
    func fetchRepos() async throws -> [GitHubRepo] {
        let url = URL(string: "\(baseURL)/user/repos?per_page=100&sort=updated")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let rawRepos = try decoder.decode([GitHubRawRepo].self, from: data)
        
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
        let url = URL(string: "\(baseURL)/repos/\(repo.fullName)/branches")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let branchList = try JSONDecoder().decode([BranchInfo].self, from: data)
        branches = branchList.map { $0.name }
        return branches
    }
    
    func cloneRepo(_ repo: GitHubRepo, branch: String, to localURL: URL) async throws {
        // In a real app, this would use a git library or shell command
        // For now, we simulate the clone
        currentRepo = repo
        selectedBranch = branch
        try await Task.sleep(nanoseconds: 2_000_000_000) // Simulate 2s clone
    }
    
    func commitAndPush(message: String, files: [String]) async throws {
        // Simulate commit and push
        try await Task.sleep(nanoseconds: 1_500_000_000)
    }
    
    func triggerBuild() async throws -> CodeThread.BuildStatus {
        // Simulate build trigger
        try await Task.sleep(nanoseconds: 3_000_000_000)
        return .success(lastBuild: Date())
    }
    
    func getBuildStatus() async -> CodeThread.BuildStatus {
        return .success(lastBuild: Date().addingTimeInterval(-180))
    }
    
    func listRepoFiles(owner: String, repo: String) async throws -> [String] {
        // Stub — returns empty list until real implementation
        return []
    }
    
    func getRepoFileContent(owner: String, repo: String, path: String) async throws -> String {
        // Stub — returns empty string until real implementation
        return ""
    }
}

struct GitHubRawRepo: Codable {
    let id: Int
    let name: String
    let fullName: String
    let htmlUrl: String
    let defaultBranch: String
    let isPrivate: Bool
}

struct BranchInfo: Codable {
    let name: String
}
