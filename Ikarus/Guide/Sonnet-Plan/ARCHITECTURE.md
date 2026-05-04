# IKARUS — ARKITEKTURÖVERSIKT

> Teknisk arkitektur för implementationen.

---

## ARKITEKTURMÖNSTER

Ikarus följer **MVVM** med SwiftUI:
- **Models** — Datastrukturer (Codable, Identifiable)
- **Services** — API-klienter, lagring (Singleton/Actor)
- **Intelligence** — AI-klassificering, routing, indexering
- **Memory** — Långtidsminne, sessions, kunskap
- **Views** — SwiftUI-vyer med `@StateObject`, `@ObservedObject`, `@EnvironmentObject`
- **ViewModels** — Inbäddade i Views som `@StateObject`

---

## DATAFLÖDE

```
User Input
    ↓
ChatView (SwiftUI)
    ↓
ChatViewModel (@StateObject)
    ↓
PromptIntelligence.classify() ← Gpt-oss-120b
    ↓
[om Ikarus Code: AgentRouter.route()]
    ↓
OpenRouterService.sendMessage() / LocalModelService.generate()
    ↓
StreamingParser (SSE)
    ↓
CostTrackerService.track()
    ↓
StorageService.saveThread()
    ↓
ChatView uppdateras (streaming)
```

---

## INTELLIGENCE-LAGRET

### PromptIntelligence.swift
```swift
@Observable class PromptIntelligence {
    // Klassificerar förfrågningar via Gpt-oss-120b
    func classify(_ message: String) async -> RequestType
    func buildSystemPrompt(context: PromptContext) -> String
    
    enum RequestType {
        case simple        // Direkt svar
        case complex       // Multi-step, behöver context
        case codeRelated   // Routing till Ikarus Code
        case statusQuery   // Frågom om pågående processer
    }
}
```

### RepoIndexer.swift
```swift
@Observable class RepoIndexer {
    // Indexerar repo via Qwen1.7B (lokal)
    func indexRepository(path: String, branch: String) async
    func buildRepoContext() -> String
    func searchCode(query: String) async -> [CodeSearchResult]
    
    // Körs i bakgrunden vid kloning
    private func buildFileTree() async
    private func detectStack() async
    private func extractPatterns() async
    private func indexGitHistory() async
    private func createIKARUSmd() async
}
```

### AgentRouter.swift
```swift
@Observable class AgentRouter {
    var activeAgent: AgentMode = .auto
    
    enum AgentMode: String, CaseIterable {
        case auto = "AUTO"
        case architect = "Architect"
        case coder = "Coder"
        case debug = "Debug"
        case plan = "Plan"
        case chat = "Chat"
        
        var defaultModel: AIModel { /* se SELF-INSTRUCTIONS */ }
        var systemPrompt: String { SystemPrompts.forAgent(self) }
        var sfSymbol: String { /* se SELF-INSTRUCTIONS */ }
    }
    
    func route(message: String) async -> AgentMode
    // Klassificerar med Qwen3.6plus (snabb call via OpenRouter)
}
```

### SystemPrompts.swift
```swift
struct SystemPrompts {
    static func forAgent(_ agent: AgentRouter.AgentMode) -> String
    // Returnerar respektive systemprompt från User-blueprint.md
    // Ersätter {REPO_NAME}, {BRANCH}, etc. med faktiska värden
}
```

---

## MEMORY-LAGRET

### MemorySystem.swift
```swift
@Observable class MemorySystem {
    // Lagrar konversationsepisoder + fakta
    func appendMessage(sessionId: String, role: String, content: String)
    func retrieveContext(sessionId: String, query: String, budget: Int) async -> MemoryContext
    func retrieveLongTerm(query: String, k: Int) async -> [MemoryItem]
    func saveFact(key: String, content: String, tags: [String])
    func learnFromConversation(sessionId: String, userMsg: String, assistantResponse: String)
    func buildProfileContext() -> String
}
```

### SessionManager.swift
```swift
@Observable class SessionManager {
    // Hanterar aktiv session och historik
    var activeSessionId: String
    var history: [Message]
    var historySummary: String?
    
    func compressHistoryIfNeeded() async
    func startNewSession() -> String
    func loadSession(id: String) async
}
```

### KnowledgeLoader.swift
```swift
class KnowledgeLoader {
    // Laddar statisk kunskap från MD-filer i Resources/Knowledge/
    func buildSystemContext(query: String, isVoice: Bool) -> String
    // Topic-map: ios → iOS-kunskap.md, github → GitHub-kunskap.md etc.
}
```

---

## SERVICES

### OpenRouterService.swift
```swift
actor OpenRouterService {
    func sendMessage(
        messages: [ChatMessage],
        model: AIModel,
        systemPrompt: String?,
        stream: Bool
    ) async throws -> AsyncThrowingStream<StreamChunk, Error>
    
    // SSE-parsing för streaming
    // Räknar tokens → CostTrackerService
}
```

### LocalModelService.swift
```swift
actor LocalModelService {
    // Qwen1.7B: via MLX eller GGUF på enheten
    func generate(prompt: String, maxTokens: Int) async throws -> AsyncThrowingStream<String, Error>
    func isModelAvailable() -> Bool
    func downloadModelIfNeeded() async throws
}
```

### AppleOnDeviceService.swift (att skapa)
```swift
actor AppleOnDeviceService {
    // Apple Foundation Models (iOS 18.1+)
    @available(iOS 18.1, *)
    func generate(prompt: String) async throws -> String
}
```

### CostTrackerService.swift
```swift
@Observable class CostTrackerService {
    var totalCostUSD: Double
    var dailyCosts: [Date: Double]
    var modelBreakdown: [String: Double]
    
    func track(model: AIModel, inputTokens: Int, outputTokens: Int)
    func getCostForPeriod(days: Int) -> Double
}
```

### StorageService.swift
```swift
actor StorageService {
    // iCloud + lokal lagring
    func saveThread(_ thread: Thread) async
    func loadThreads() async -> [Thread]
    func saveSettings(_ settings: AppSettings) async
    func loadSettings() async -> AppSettings
}
```

---

## VIEWS HIERARCHY

```
IkarusApp
└── ContentView (TabView)
    ├── ChatView (Tab 1: Chat/Code)
    │   ├── NavigationStack
    │   │   └── IkarusHeaderView
    │   │       ├── InitialButton
    │   │       ├── SegmentedControl (Chat | Code)
    │   │       └── DiscoverButton
    │   ├── IkarusOrbView (center, tom chatt)
    │   │   └── "Ikarus" text med gloss
    │   ├── ScrollView (meddelanden)
    │   │   └── ForEach MessageBubble
    │   │       ├── ThinkingStepsView (om thinking)
    │   │       └── MarkdownContent
    │   └── ChatInputBar (floating)
    │       ├── PlusButton
    │       ├── ModelButton (cirkel med modell-ikon)
    │       ├── Spacer
    │       ├── FocusButton
    │       ├── MicButton
    │       └── VoiceButton (teal)
    │
    ├── ThreadListView (Tab 2: Trådar)
    │   ├── SearchBar
    │   └── ForEach ThreadCell
    │
    └── (Discover via header-knapp, ej tab)
        └── DiscoverView
            ├── CategoryTabs (sticky)
            └── ForEach NewsCard

Sheets (modala):
    ModelSelectorSheet
    SettingsView
    VoiceModeView
    GitHubSetupSheet (Ikarus Code)
    FilterSheet (Discover)
```

---

## XCODE-PROJEKTKRAV

### Deployment Target: iOS 17.0+
### Swift: 5.9+
### SwiftUI: Hela appen

### Capabilities:
- iCloud (CloudKit för Thread-sync)
- Microphone (Voice mode)
- Keychain (API-nycklar)

### Info.plist nyckelrader:
```xml
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
<key>NSMicrophoneUsageDescription</key>
<string>Ikarus behöver mikrofon för röstmeddelanden</string>
<key>NSCameraUsageDescription</key>
<string>Ikarus behöver kamera för att bifoga bilder</string>
```

### Paket/Beroenden:
- **Ingen extern package manager** — ren native SwiftUI
- MLX Swift (lokal Qwen1.7B) — om tillgängligt, annars fallback
- Apple Foundation Models SDK (iOS 18.1+)

---

## APP-IKON SPECIFIKATION

**Vit premium-ikon med grekisk gud-känsla:**
- Bakgrund: Ren vit (#FFFFFF)
- Motiv: Bevingat I (Ikaros-vingar) eller stiliserad sol + vingar
- Färg: Guld/teal gradient på motivet
- Stil: Minimalistisk, premium
- Storlek: 1024×1024pt för App Store

---

## TESTNING & VERIFIERING

Efter varje fas:
1. Verifiera att Swift-koden kompilerar (syntax check)
2. Verifiera mot skärmbild
3. Uppdatera PROGRESS.md

Slutkontroll (FAS 12):
1. Jämför varje vy mot motsvarande skärmbild
2. Kontrollera alla modell-slugs är korrekta
3. Kontrollera att Qwen1.7B är default
4. Kontrollera att Info.plist har rätt encryption-flagga
5. Kontrollera branch `Sonnet-5maj` skapades korrekt
