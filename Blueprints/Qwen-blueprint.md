# Ikarus — Qwen Implementation Blueprint

## Arkitekturöversikt

```
Ikarus/
├── App/
│   ├── IkarusApp.swift              # Main app entry
│   ├── ContentView.swift            # Root view with tab navigation
│   └── Theme.swift                  # Color/theme constants
├── Models/
│   ├── AIModel.swift                # Model definitions with pricing
│   ├── Message.swift                # Chat message models
│   ├── Thread.swift                 # Thread/history models
│   ├── Settings.swift               # User settings
│   ├── NewsArticle.swift            # News article models
│   └── CodeModels.swift             # Code-specific models (repo, branch, etc.)
├── Services/
│   ├── OpenRouterService.swift      # OpenRouter API client
│   ├── TavilyService.swift          # Tavily web search
│   ├── GitHubService.swift          # GitHub integration
│   ├── ElevenLabsService.swift      # TTS for voice mode
│   ├── GeminiService.swift          # STT for voice mode
│   ├── LocalModelService.swift      # Qwen1.7B local inference
│   ├── AppleOnDeviceService.swift   # Apple Foundation models
│   ├── StorageService.swift         # iCloud + local storage
│   ├── CostTrackerService.swift     # Cost tracking
│   └── NewsGenerationService.swift  # Qwen1.7B + Tavily news
├── Intelligence/
│   ├── PromptIntelligence.swift     # GPT-oss-120b classification
│   ├── RepoIndexer.swift            # Qwen1.7B repo indexing
│   ├── AgentRouter.swift            # Auto agent routing
│   └── SystemPrompts.swift          # All agent system prompts
├── Memory/
│   ├── MemorySystem.swift           # Long-term memory
│   ├── SessionManager.swift         # Session history + summarization
│   └── KnowledgeLoader.swift        # Static knowledge files
├── Views/
│   ├── Chat/
│   │   ├── ChatView.swift           # Main chat view
│   │   ├── ChatInputBar.swift       # Input bar with +, model, voice
│   │   ├── MessageBubble.swift      # Message rendering
│   │   ├── ThinkingSteps.swift      # Thinking process display
│   │   └── ModelSelectorSheet.swift # Model picker bottom sheet
│   ├── Code/
│   │   ├── CodeView.swift           # Ikarus Code main view
│   │   ├── GitHubSetupSheet.swift   # GitHub repo setup
│   │   ├── AgentChipBar.swift       # Agent mode chips
│   │   └── BuildStatusView.swift    # Build status display
│   ├── Thread/
│   │   ├── ThreadListView.swift     # Thread list
│   │   └── ThreadCell.swift         # Thread cell component
│   ├── Discover/
│   │   ├── DiscoverView.swift       # News/discover main view
│   │   ├── NewsCard.swift           # News card component
│   │   ├── CategoryTabs.swift       # Category tab bar
│   │   └── FilterSheet.swift        # Feed filter sheet
│   ├── Settings/
│   │   ├── SettingsView.swift       # Settings main view
│   │   ├── ModelSettingsView.swift  # Model selection subviews
│   │   ├── MemorySettingsView.swift # Memory management
│   │   └── CostTrackingView.swift   # Cost tracking view
│   └── Voice/
│       └── VoiceModeView.swift      # Voice mode interface
├── Resources/
│   ├── Assets.xcassets/             # App icons, model images
│   ├── Models/                      # Qwen1.7B model files
│   └── Knowledge/                   # Static knowledge MD files
└── Supporting/
    ├── Info.plist                   # App configuration
    ├── Ikarus.entitlements          # iCloud entitlement
    └── NoEncryption.plist           # ITSAppUsesNonExemptEncryption = false
```

## Implementation Order

1. Models + Theme → Foundation
2. Services → API clients
3. Intelligence + Memory → Smart systems
4. Views → UI components
5. App assembly → Wire everything together
6. Resources → Icons, images, model files

## Key Technical Decisions

### OpenRouter API
- Base URL: https://openrouter.ai/api/v1
- Headers: Authorization Bearer + HTTP-Referer + X-Title
- Streaming responses via SSE
- Cost tracking via response headers (model, tokens)

### Local Models (Qwen1.7B + Apple On-Device)
- Qwen1.7B: Core ML / MLModel inference
- Apple On-Device: MLComputeUnits or FoundationModels framework
- Zero API cost, zero network dependency

### Storage
- UserDefaults for simple settings
- FileManager for threads, messages, knowledge files
- NSUbiquitousKeyValueStore for iCloud sync of settings
- iCloud Documents for thread/message sync

### Voice Mode
- Gemini: Speech-to-Text (STT) via Google Cloud Speech API
- ElevenLabs: Text-to-Speech (TTS) via their REST API
- AVAudioSession for recording/playback

### Repo Indexing (Qwen1.7B)
- File tree traversal
- Dependency graph parsing
- Pattern extraction
- Stored as structured RepoSnapshot

### Prompt Intelligence (GPT-oss-120b)
- Request classification (status/conversation/direct)
- Task complexity estimation
- Intent confidence scoring
- Recent answer cache

## Agent System Prompts
All 5 agent prompts stored in SystemPrompts.swift:
- Architect: Qwen3.6plus
- Coder: Deepseek-v4-Flash
- Debug: Deepseek-v4-Pro
- Plan: Qwen3.6plus
- Chat: Gpt-oss-120b

## Cost Tracking
- Per-request token counting
- Model pricing lookup from AIModel definitions
- Accumulated daily/monthly cost
- Displayed in Settings → Cost Tracking

## Default Model
Qwen1.7B (local/qwen1.7b) as default on first launch.
