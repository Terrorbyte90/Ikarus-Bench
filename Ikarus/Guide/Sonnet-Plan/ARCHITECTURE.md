# IKARUS — ARKITEKTUR

> Teknisk arkitekturplan för implementationen.

---

## MÖNSTER: MVVM + SwiftUI

- **Models** — Datastrukturer (Codable, Identifiable)
- **Services** — API-klienter, lagring (Actor/Singleton)
- **Intelligence** — AI-klassificering, routing, indexering
- **Memory** — Långtidsminne, sessioner, kunskap
- **Views** — SwiftUI med @StateObject, @ObservedObject, @EnvironmentObject

---

## DATAFLÖDE

```
User Input
    ↓
ChatView (@StateObject ChatViewModel)
    ↓
PromptIntelligence.classify() ← openai/gpt-oss-120b
    ↓
[om Ikarus Code] AgentRouter.route()
    ↓
OpenRouterService.stream() / LocalModelService.generate()
    ↓
SSE StreamingParser
    ↓
CostTrackerService.track()
    ↓
StorageService.saveThread()  →  iCloud
    ↓
UI uppdateras (streaming tokens)
```

---

## INTELLIGENCE-LAGRET

```swift
// SystemPrompts.swift
struct SystemPrompts {
    static func forAgent(_ agent: AgentMode) -> String
    // Läser agent-specifik systemprompt från User-blueprint.md
    // Ersätter {REPO_NAME}, {BRANCH} etc med faktiska värden
}

// AgentRouter.swift
@Observable class AgentRouter {
    var activeAgent: AgentMode = .auto
    func route(message: String, context: String) async -> AgentMode
    // Klassificerar med qwen/qwen3.6-plus (snabb call)
}

enum AgentMode: String, CaseIterable {
    case auto      = "AUTO"
    case architect = "Architect"
    case coder     = "Coder"
    case debug     = "Debug"
    case plan      = "Plan"
    case chat      = "Chat"
}

// PromptIntelligence.swift
@Observable class PromptIntelligence {
    func classify(_ message: String) async -> RequestType
    enum RequestType { case simple, complex, codeRelated, statusQuery }
}

// RepoIndexer.swift  
@Observable class RepoIndexer {
    func indexRepository(url: String, branch: String) async
    func buildRepoContext() -> String
    func searchCode(query: String) async -> [CodeSearchResult]
}
```

---

## MEMORY-LAGRET

```swift
// MemorySystem.swift
@Observable class MemorySystem {
    func appendMessage(sessionId: String, role: String, content: String)
    func retrieveContext(sessionId: String, query: String, budget: Int) async -> MemoryContext
    func retrieveLongTerm(query: String, k: Int) async -> [MemoryItem]
    func saveFact(key: String, content: String, tags: [String])
    func learnFromConversation(sessionId: String, userMsg: String, response: String)
    func buildProfileContext() -> String
}

// SessionManager.swift
@Observable class SessionManager {
    var activeSessionId: String
    var history: [Message]
    var historySummary: String?
    func compressHistoryIfNeeded() async
    func startNewSession() -> String
}

// KnowledgeLoader.swift
class KnowledgeLoader {
    func buildSystemContext(query: String, isVoice: Bool) -> String
    // Läser MD-filer från Resources/Knowledge/
}
```

---

## SERVICES (BEFINTLIGA — LÄS INNAN UPPDATERING)

### OpenRouterService.swift
```swift
actor OpenRouterService {
    func sendMessage(
        messages: [ChatMessage],
        model: AIModel,
        systemPrompt: String?,
        thinking: Bool,
        stream: Bool
    ) async throws -> AsyncThrowingStream<StreamChunk, Error>
    // SSE parsing för streaming
    // Rapporterar tokens till CostTrackerService
}
```

### LocalModelService.swift
```swift
actor LocalModelService {
    // Qwen1.7B via llama.cpp / MLX
    func generate(prompt: String, maxTokens: Int) async throws -> AsyncThrowingStream<String, Error>
    func isModelAvailable() -> Bool
}
```

---

## VIEWS HIERARCHY

```
IkarusApp
└── ContentView (TabView, 2 tabbar)
    ├── Tab 1: ChatView
    │   ├── IkarusHeader (initial, segment, discover)
    │   ├── IkarusOrbView (tom chatt)
    │   ├── ScrollView
    │   │   └── ForEach Message
    │   │       ├── ThinkingStepsView
    │   │       └── MessageBubbleView (markdown)
    │   └── ChatInputBar (floating, .overlay)
    │       ├── PlusButton → AttachmentSheet
    │       ├── ModelButton → ModelSelectorSheet
    │       ├── FocusButton
    │       ├── MicButton
    │       └── VoiceButton (teal) → VoiceModeView
    │
    └── Tab 2: ThreadListView
        ├── SearchBar
        └── ForEach ThreadCell → ChatView(thread)

Modala sheets:
    ModelSelectorSheet
    SettingsView (från initial-cirkel)
    DiscoverView (från discover-knapp)
    VoiceModeView (full-screen)
    GitHubSetupSheet (Ikarus Code)
    FilterSheet (Discover)
    AttachmentSheet (+)
```

---

## XCODE-KRAV

```
Deployment Target: iOS 17.0+
Swift: 5.9+
Capabilities: iCloud, Microphone, Keychain
Info.plist:
  ITSAppUsesNonExemptEncryption = false
  NSMicrophoneUsageDescription = "..."
  NSCameraUsageDescription = "..."
```

---

## APP-IKON

- Bakgrund: Ren vit #FFFFFF
- Motiv: Stiliserade vingar / I med vingar
- Färg: Guld/teal gradient
- Stil: Minimalistisk, premium, 1024×1024pt
