# Ikarus — README

## Projektöversikt

Ikarus är en SwiftUI iOS-app som är en identisk kopia av Perplexity's app,
med följande kärnfunktioner:

- **Central chattvy** med AI-modeller via OpenRouter API
- **Ikarus Code** — GitHub-integrerad kodassistent med 5 agenter
- **Upptäck** — AI-genererade nyheter via Qwen1.7B + Tavily
- **Voice Mode** — ElevenLabs TTS + Gemini STT
- **Trådar** — Konversationshistorik med sökning
- **Inställningar** — Full konfiguration + kostnadsuppföljning

## Arkitektur

### Modeller
Alla AI-modeller definieras i [`AIModel.swift`](Ikarus/Models/AIModel.swift) med:
- OpenRouter slug
- Input/output-priser per miljon tokens
- Icon-namn för UI
- Stöd för thinking-mode

### Tjänster (Services)

| Tjänst | Fil | Ansvar |
|--------|-----|--------|
| OpenRouter | `OpenRouterService.swift` | AI API-anrop, streaming, kostnad |
| Tavily | `TavilyService.swift` | Webbsökning för nyheter |
| GitHub | `GitHubService.swift` | Repo-kloning, commits, push, builds |
| ElevenLabs | `ElevenLabsService.swift` | Text-to-Speech |
| Gemini | `GeminiService.swift` | Speech-to-Text |
| LocalModel | `LocalModelService.swift` | Qwen1.7B lokal inference |
| AppleOnDevice | `AppleOnDeviceService.swift` | Apple Foundation Models |
| Storage | `StorageService.swift` | iCloud + lokal lagring |
| CostTracker | `CostTrackerService.swift` | Kostnadsuppföljning |
| NewsGeneration | `NewsGenerationService.swift` | Nyhetsgenerering |

### Intelligence

| Komponent | Fil | Ansvar |
|-----------|-----|--------|
| PromptIntelligence | `PromptIntelligence.swift` | Request-klassificering (GPT-oss-120b) |
| RepoIndexer | `RepoIndexer.swift` | Repo-indexering (Qwen1.7B) |
| AgentRouter | `AgentRouter.swift` | Auto-routing till rätt agent |
| SystemPrompts | `SystemPrompts.swift` | Alla 5 agent-systemprompts |

### Minne

| Komponent | Fil | Ansvar |
|-----------|-----|--------|
| MemorySystem | `MemorySystem.swift` | Långtidsminne, fakta, auto-learning |
| SessionManager | `SessionManager.swift` | Session-historik, sammanfattning |
| KnowledgeLoader | `KnowledgeLoader.swift` | Statisk kunskap (MD-filer) |

### Vyer

#### Chat
- `ChatView.swift` — Huvudvy med toggle Chat/Code
- `ChatInputBar.swift` — Inputfält med +, modellbild, voice
- `MessageBubble.swift` — Meddelanderendering (markdown, code, thinking)
- `ThinkingSteps.swift` — Tänkande-steg med animation
- `ModelSelectorSheet.swift` — Modellväljare (bottom sheet)

#### Code
- `CodeView.swift` — Ikarus Code huvudvy
- `GitHubSetupSheet.swift` — GitHub repo-anslutning
- `AgentChipBar.swift` — Agent-mode chips (AUTO, Architect, Coder, Debug, Plan, Chat)
- `BuildStatusView.swift` — Build-status UI

#### Thread
- `ThreadListView.swift` — Trådlista med sökning
- `ThreadCell.swift` — Tråd-cell med titel, ingress, metadata

#### Discover
- `DiscoverView.swift` — Nyhetsvy med kategorier
- `NewsCard.swift` — Nyhetskort med bild
- `CategoryTabs.swift` — Kategori-tabbar
- `FilterSheet.swift` — Flödesinställningar

#### Settings
- `SettingsView.swift` — Inställningar huvudvy
- `ModelSettingsView.swift` — Modellval
- `MemorySettingsView.swift` — Minneshantering
- `CostTrackingView.swift` — Kostnadsuppföljning

#### Voice
- `VoiceModeView.swift` — Voice mode gränssnitt

## Projektstruktur

```
Ikarus/
├── App/                    # App entry, theme
├── Models/                 # Data models
├── Services/               # API clients, storage
├── Intelligence/           # Prompt intelligence, agents
├── Memory/                 # Memory systems
├── Views/                  # All SwiftUI views
│   ├── Chat/
│   ├── Code/
│   ├── Thread/
│   ├── Discover/
│   ├── Settings/
│   └── Voice/
├── Resources/              # Assets, model files, knowledge
└── Supporting/             # Info.plist, entitlements
```

## API-nycklar

Alla nycklar hämtas från macOS-nyckelringen (Keychain):
- `IKARUS_OPENROUTER_KEY`
- `IKARUS_TAVILY_KEY`
- `IKARUS_GITHUB_TOKEN`
- `IKARUS_ELEVENLABS_KEY`
- `IKARUS_GEMINI_KEY`

## Bygg & Kör

1. Öppna `Ikarus.xcodeproj` i Xcode
2. Välj target: Ikarus (iOS)
3. Kör på simulator eller enhet
4. API-nycklar hämtas automatiskt från Keychain

## Viktiga Designbeslut

- **Ingen kryptering** — `ITSAppUsesNonExemptEncryption = false`
- **Qwen1.7B som default** — Lokal modell, ingen API-kostnad
- **iCloud-sync** — Inställningar och trådar synkas via iCloud
- **Streaming** — Alla OpenRouter-svar streamas via SSE
- **Agent-auto** — AUTO-läge klassificerar och routar automatiskt

## Modellista

Se [`User-blueprint.md`](User-blueprint.md) för komplett modellista med priser.

## Blueprint-dokument

- [`User-blueprint.md`](User-blueprint.md) — Användarperspektiv, design, modeller
- [`Qwen-blueprint.md`](Qwen-blueprint.md) — Implementationsdetaljer, arkitektur
