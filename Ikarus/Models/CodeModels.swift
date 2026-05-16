import SwiftUI

struct GitHubRepo: Codable, Identifiable {
    let id: Int
    let name: String
    let fullName: String
    let htmlUrl: String
    let defaultBranch: String
    let isPrivate: Bool
    var selectedBranch: String?
    
    var displayName: String {
        fullName
    }
}

struct CodeThread: Identifiable, Codable {
    let id: String
    var repoName: String
    var branchName: String
    var title: String
    var preview: String
    var timestamp: Date
    var messages: [Message]
    var isPushed: Bool
    var buildStatus: BuildStatus
    
    enum BuildStatus: Codable {
        case idle
        case building(startTime: Date)
        case success(lastBuild: Date)
        case failure(errorCount: Int, lastBuild: Date)
    }
    
    var branchDisplay: String {
        branchName
    }
    
    var pushStatusDisplay: String {
        isPushed ? "Pushat" : "Ej pushat"
    }
    
    var pushStatusColor: Color {
        isPushed ? Theme.success : Theme.error
    }
    
    var pushStatusBackground: Color {
        isPushed ? Theme.successBackground : Theme.errorBackground
    }
    
    init(
        id: String = UUID().uuidString,
        repoName: String,
        branchName: String,
        title: String,
        preview: String,
        timestamp: Date = Date(),
        messages: [Message] = [],
        isPushed: Bool = false,
        buildStatus: BuildStatus = .idle
    ) {
        self.id = id
        self.repoName = repoName
        self.branchName = branchName
        self.title = title
        self.preview = preview
        self.timestamp = timestamp
        self.messages = messages
        self.isPushed = isPushed
        self.buildStatus = buildStatus
    }
}

enum AgentMode: String, Codable, CaseIterable {
    case auto = "AUTO"
    case architect = "Architect"
    case coder = "Coder"
    case debug = "Debug"
    case plan = "Plan"
    case chat = "Chat"
    
    var icon: String {
        switch self {
        case .auto: return "sparkles"
        case .architect: return "building.columns"
        case .coder: return "chevron.left.forwardslash.chevron.right"
        case .debug: return "ant"
        case .plan: return "list.bullet.clipboard"
        case .chat: return "bubble.left"
        }
    }
    
    var defaultModel: String {
        switch self {
        case .auto: return "qwen3.6-plus"
        case .architect: return "qwen3.6-plus"
        case .coder: return "deepseek-v4-flash"
        case .debug: return "deepseek-v4-pro"
        case .plan: return "qwen3.6-plus"
        case .chat: return "gpt-oss-120b"
        }
    }
}

struct RepoSnapshot: Codable {
    var root: String
    var branches: [BranchInfo]
    var files: [RepoFileMeta]
    var stackSummary: String
    var lastCommits: [GitCommit]
    var dirty: Bool
    
    struct BranchInfo: Codable {
        let name: String
        let head: String
    }
    
    struct RepoFileMeta: Codable {
        let path: String
        let size: Int
        let language: String?
    }
    
    struct GitCommit: Codable {
        let hash: String
        let message: String
        let date: String
    }
}

extension CodeThread.BuildStatus: Equatable {
    static func == (lhs: CodeThread.BuildStatus, rhs: CodeThread.BuildStatus) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle):
            return true
        case (.building(let a), .building(let b)):
            return abs(a.timeIntervalSince(b)) < 2
        case (.success(let a), .success(let b)):
            return abs(a.timeIntervalSince(b)) < 2
        case (.failure(let c1, let d1), .failure(let c2, let d2)):
            return c1 == c2 && abs(d1.timeIntervalSince(d2)) < 2
        default:
            return false
        }
    }
}
