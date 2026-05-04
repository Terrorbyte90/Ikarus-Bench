import Foundation

@MainActor
class LocalModelService: ObservableObject {
    static let shared = LocalModelService()
    
    @Published var isModelLoaded: Bool = false
    @Published var isLoading: Bool = false
    
    private init() {}
    
    func loadModel() async {
        isLoading = true
        // Simulate loading Qwen1.7B model
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        isModelLoaded = true
        isLoading = false
    }
    
    func generateResponse(prompt: String, maxTokens: Int = 512) async -> String {
        // In production, this would use CoreML/MLModel to run Qwen1.7B
        // For now, return a placeholder
        return "Qwen1.7B svar: \(prompt.prefix(50))..."
    }
    
    func indexRepo(files: [String]) async -> RepoSnapshot {
        // Qwen1.7B indexes the repo
        var snapshot = RepoSnapshot(
            root: "",
            branches: [],
            files: [],
            stackSummary: "",
            lastCommits: [],
            dirty: false
        )
        
        for file in files {
            let ext = (file as NSString).pathExtension
            let language = languageForExtension(ext)
            snapshot.files.append(RepoSnapshot.RepoFileMeta(
                path: file,
                size: Int.random(in: 100...10000),
                language: language
            ))
        }
        
        return snapshot
    }
    
    private func languageForExtension(_ ext: String) -> String? {
        let map: [String: String] = [
            "swift": "Swift",
            "kt": "Kotlin",
            "java": "Java",
            "js": "JavaScript",
            "ts": "TypeScript",
            "py": "Python",
            "rb": "Ruby",
            "go": "Go",
            "rs": "Rust",
            "md": "Markdown",
            "json": "JSON",
            "yaml": "YAML",
            "xml": "XML",
            "html": "HTML",
            "css": "CSS",
            "sql": "SQL"
        ]
        return map[ext.lowercased()]
    }
}
