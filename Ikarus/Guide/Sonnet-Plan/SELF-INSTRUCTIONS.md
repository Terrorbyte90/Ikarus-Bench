# SELF-INSTRUCTIONS FÖR CLAUDE SONNET — IKARUS-PROJEKTET

> **VIKTIGT:** Läs denna fil INNAN du gör NÅGONTING annat i projektet.
> Denna fil skrevs av Claude Sonnet (5 maj 2026, session 1) som ett memo
> till framtida sessioner. Följ dessa instruktioner exakt.

---

## VART DU ÄR

Du befinner dig i GitHub-repot `Terrorbyte90/Ikarus` — ett iOS SwiftUI-projekt.

Huvudbranchen är `main`. Du ska skapa och pusha till branch `Sonnet-5maj` när du är klar.

---

## PROJEKTETS MÅL

Omarbeta hela Ikarus-appen så att:
1. Designen är **identisk med Perplexity-appen** (se skärmbilder nedan)
2. Appen heter **"Ikarus"** (inte Perplexity) — samma typsnitt och design
3. AI-modellerna definierade i `AIModel.swift` används korrekt
4. Allt är produktionsklart och körbart i Xcode

---

## FAS-UPPDELNING — FÖLJ EXAKT DENNA ORDNING

### FAS 1 (KLAR — gjord 5 maj 2026, session 1)
- [x] Läst User-blueprint.md (89KB)
- [x] Läst README.md  
- [x] Kartlagt projektstrukturen
- [x] Analyserat AIModel.swift (18 modeller definierade)
- [x] Kartlagt Views/, Services/, Models/, Intelligence/ mappar
- [x] Skapade Sonnet-Plan/ mapp med denna fil + analysdokument

### FAS 2 — Models & Core Services
Filer att skapa/uppdatera:
- [ ] `Ikarus/Models/AIModel.swift` — Verifiera alla 18 modeller, slugs, priser (SE LISTA NEDAN)
- [ ] `Ikarus/Models/Message.swift` — Läs befintlig, lägg till fält för thinking/attachments
- [ ] `Ikarus/Models/Thread.swift` — Läs befintlig, verifiera struktur
- [ ] `Ikarus/Models/Settings.swift` — Läs befintlig, lägg till saknade inställningar
- [ ] `Ikarus/Intelligence/SystemPrompts.swift` — Skapa med alla 5 agent-systemprompts
- [ ] `Ikarus/Intelligence/AgentRouter.swift` — AUTO-routing logik
- [ ] `Ikarus/Intelligence/PromptIntelligence.swift` — Request-klassificering via Gpt-oss-120b
- [ ] `Ikarus/Intelligence/RepoIndexer.swift` — Repo-indexering via Qwen1.7B

### FAS 3 — App Entry & ContentView
Filer:
- [ ] `Ikarus/App/IkarusApp.swift` — App entry med korrekt setup
- [ ] `Ikarus/Views/ContentView.swift` — Tab bar: Chat, Threads, Discover + navigering

### FAS 4 — Chat-vyn (VIKTIGAST)
Filer:
- [ ] `Ikarus/Views/Chat/ChatView.swift` — Huvudvy med Chat/Code toggle
- [ ] `Ikarus/Views/Chat/ChatInputBar.swift` — Input med +, modellbild, voice-knapp
- [ ] `Ikarus/Views/Chat/MessageBubble.swift` — Markdown-rendering med code blocks, thinking
- [ ] `Ikarus/Views/Chat/ThinkingSteps.swift` — Animerade tänkandesteg
- [ ] `Ikarus/Views/Chat/ModelSelectorSheet.swift` — Bottom sheet modellväljare
- [ ] `Ikarus/Views/Chat/IkarusOrb.swift` — Premium teal orb animation

### FAS 5 — Thread-vyn
Filer:
- [ ] `Ikarus/Views/Thread/ThreadListView.swift`
- [ ] `Ikarus/Views/Thread/ThreadCell.swift`

### FAS 6 — Discover-vyn
Filer:
- [ ] `Ikarus/Views/Discover/DiscoverView.swift`
- [ ] `Ikarus/Views/Discover/NewsCard.swift`
- [ ] `Ikarus/Views/Discover/CategoryTabs.swift`
- [ ] `Ikarus/Views/Discover/FilterSheet.swift`

### FAS 7 — Settings-vyn
Filer:
- [ ] `Ikarus/Views/Settings/SettingsView.swift`
- [ ] `Ikarus/Views/Settings/ModelSettingsView.swift`
- [ ] `Ikarus/Views/Settings/CostTrackingView.swift`
- [ ] `Ikarus/Views/Settings/MemorySettingsView.swift`

### FAS 8 — Ikarus Code
Filer:
- [ ] `Ikarus/Views/Code/CodeView.swift`
- [ ] `Ikarus/Views/Code/GitHubSetupSheet.swift`
- [ ] `Ikarus/Views/Code/AgentChipBar.swift`
- [ ] `Ikarus/Views/Code/BuildStatusView.swift`

### FAS 9 — Voice Mode
Fil:
- [ ] `Ikarus/Views/Voice/VoiceModeView.swift`

### FAS 10 — Memory System
Filer:
- [ ] `Ikarus/Memory/MemorySystem.swift`
- [ ] `Ikarus/Memory/SessionManager.swift`
- [ ] `Ikarus/Memory/KnowledgeLoader.swift`

### FAS 11 — App Resources & Xcode Config
- [ ] `Ikarus/Resources/Assets.xcassets` — App-ikon (vit premium), modell-ikoner
- [ ] `Ikarus/Supporting/Info.plist` — ITSAppUsesNonExemptEncryption = false
- [ ] `Ikarus.xcodeproj/project.pbxproj` — Alla filer registrerade

### FAS 12 — SLUTSTEG
- [ ] Skapa branch `Sonnet-5maj`
- [ ] Pusha allt till `Sonnet-5maj`
- [ ] Uppdatera `Sonnet-Plan/PROGRESS.md`

---

## DESIGN-SPECIFIKATION (KOMPRIMERAD)

### Färger
```
Bakgrund:          #F9F9F9 (mycket ljust grå)
Vit yta:           #FFFFFF
Grå yta:           #F2F1EE (settings, sheets)
Teal (accent):     #2A7A7F
Text primär:       #1A1A1A
Text muted:        #8E8E93
Text faint:        #BCBCBE
Seperator:         rgba(0,0,0,0.07)
Inaktiv toggle:    #D1D1D6
```

### Typografi
```
Font:         SF Pro / System
H1 modal:     17pt, Semibold
KroppText:    16pt, Regular
Subtitel:     14pt, Regular, muted
Etikett:      13pt, Regular, muted
Meta:         12-13pt, Regular, muted
```

### Ikoner
Använd SF Symbols genomgående.

---

## AI-MODELLER (KOMPLETT LISTA)

Dessa är redan korrekt definierade i `Ikarus/Models/AIModel.swift`.
Verifiera att slugs och priser stämmer:

| Modell-ID | Namn | OpenRouter Slug | In $/M | Out $/M | Thinking | Pro | Max | Local |
|-----------|------|-----------------|--------|---------|----------|-----|-----|-------|
| qwen3.6-plus | Qwen3.6 Plus | qwen/qwen3.6-plus | 0.40 | 1.20 | ✓ | | | |
| claude-sonnet-4.6 | Claude Sonnet 4.6 | anthropic/claude-sonnet-4.6 | 3.00 | 15.00 | ✓ | | | |
| claude-opus-4.7 | Claude Opus 4.7 | anthropic/claude-opus-4.7 | 15.00 | 75.00 | ✓ | ✓ | ✓ | |
| gemini-3.1-pro | Gemini 3.1 Pro | google/gemini-3.1-pro | 1.25 | 5.00 | ✓ | | | |
| gemini-3.1-flash | Gemini 3.1 Flash | google/gemini-3.1-flash | 0.30 | 1.20 | | | | |
| gpt-5.5 | ChatGPT 5.5 | openai/gpt-5.5 | 2.50 | 10.00 | ✓ | ✓ | | |
| gpt-5.4 | ChatGPT 5.4 | openai/gpt-5.4 | 2.00 | 8.00 | ✓ | | | |
| gpt-oss-20b | ChatGPT Nano | openai/gpt-oss-20b | 0.10 | 0.40 | | | | |
| deepseek-v4-flash | Deepseek V4 Flash | deepseek/deepseek-v4-flash | 0.15 | 0.60 | | | | |
| deepseek-v4-pro | Deepseek V4 Pro | deepseek/deepseek-v4-pro | 0.50 | 2.00 | ✓ | | | |
| gpt-oss-120b | GPT-OSS-120B | openai/gpt-oss-120b | 0.20 | 0.80 | | | | |
| minimax-2.7 | MiniMax 2.7 | minimax/minimax-2.7 | 0.30 | 1.00 | | | | |
| llama-4-scout | Llama 4 Scout | meta-llama/llama-4-scout | 0.25 | 0.80 | | | | |
| qwen3-14b | Qwen3-14B | qwen/qwen3-14b | 0.15 | 0.50 | | | | |
| kimi-k2.6 | Kimi K2.6 | moonshot/kimi-k2.6 | 0.50 | 2.00 | ✓ | | | |
| grok-4.1-fast | Grok 4.1 Fast | xai/grok-4.1-fast | 0.50 | 2.00 | | | | |
| apple-on-device | Apple On-Device | apple/on-device | 0.00 | 0.00 | | | | ✓ |
| qwen1.7b | Qwen1.7B | local/qwen1.7b | 0.00 | 0.00 | | | | ✓ |

**DEFAULT MODELL: `qwen1.7b`**

---

## AGENT-MODELLER (IKARUS CODE)

| Agent | Default-modell | Ikon SF Symbol |
|-------|---------------|----------------|
| AUTO (router/classifier) | Qwen3.6plus (snabb call) | `sparkles` |
| ARCHITECT | Qwen3.6plus | `building.columns` |
| CODER | Deepseek-v4-Flash | `chevron.left.forwardslash.chevron.right` |
| DEBUG | Deepseek-v4-Pro | `ant` |
| PLAN | Qwen3.6plus | `list.bullet.clipboard` |
| CHAT | Gpt-oss-120b | `bubble.left` |
| Repo-indexering | Qwen1.7B (lokal) | - |
| Prompt Intelligence | Gpt-oss-120b | - |

---

## SKÄRMBILDER (REFERENS)

Alla skärmbilder ligger i: `Ikarus/Guide/Screenshots/`

Nyckelbilder:
- `IMG_1324.PNG` — Huvudchattvyn (startvyn)
- `IMG_1325.PNG` — Chattvyn med meddelanden
- `IMG_1338.PNG` — Modellväljare bottom sheet
- `IMG_1339.PNG` — Thinking steps expanded
- `IMG_1341.PNG` — Trådar-vyn
- `IMG_1343.PNG` — Inställningar-vyn
- `IMG_1344.PNG` — Discover-vyn
- `IMG_1345.jpg` — NewsCard expanded
- `IMG_1346.jpg` — Filter sheet
- `IMG_1347.jpg` — Ikarus Code toggle/GitHub setup
- `IMG_1414.PNG` — Settings subview: Modell
- `IMG_1415.PNG` — Settings subview: Anpassa
- `IMG_1416.PNG` — Settings subview: Minnen
- `IMG_1462.PNG` — Code view med agent chips
- `IMG_1469.PNG` — Build status
- `IMG_1470.PNG` — Voice mode
- `IMG_1471.PNG` — Attachments
- `IMG_1472.PNG` — Ikarus Code full view
- `IMG_1641.PNG` — ChatView detaljer
- `IMG_1642.PNG` — MessageBubble rendering
- `IMG_1643.PNG` — ThreadList
- `IMG_1644.PNG` — DiscoverView kompakt
- `IMG_1645.PNG` — Fullständig artikel expanded
- `IMG_1646.PNG` — FilterSheet kategorier
- `IMG_1647.PNG` — Code view agent switch
- `IMG_1746.PNG` — Kostnadsvy
- `IMG_1747.PNG` — Minnesvy

---

## NUVARANDE PROJEKTSTRUKTUR (statusen när FAS 1 avslutades)

### Models/ (6 filer — FINNS)
```
AIModel.swift       ← BRA, 18 modeller korrekt definierade
CodeModels.swift    ← Läs och verifiera
Message.swift       ← Läs och uppdatera vid behov
NewsArticle.swift   ← Läs och verifiera
Settings.swift      ← Läs och uppdatera
Thread.swift        ← Läs och verifiera
```

### Services/ (10 filer — FINNS)
```
CostTrackerService.swift
ElevenLabsService.swift
GeminiService.swift
GitHubService.swift
KeychainService.swift
LocalModelService.swift
NewsGenerationService.swift
OpenRouterService.swift
StorageService.swift
TavilyService.swift
```

### Views/ (mappar — FINNS, men filer saknas eller är ofullständiga)
```
Views/
  ContentView.swift   ← Grundskelet finns, behöver omarbetas
  Chat/               ← Troligen ofullständig
  Code/               ← Troligen ofullständig  
  Thread/             ← Troligen ofullständig
  Discover/           ← Troligen ofullständig
  Settings/           ← Troligen ofullständig
  Voice/              ← Troligen ofullständig
```

### Intelligence/ (finns som mapp)
### App/ (finns som mapp)
### Resources/ (finns som mapp)

---

## NYCKELBESLUT OCH REGLER

1. **Läs ALLTID befintlig fil innan du skriver över den.** Använd SHA från API.
2. **Appen heter "Ikarus"** — "perplexity pro" i ChatView ersätts med "Ikarus"
3. **Teal-färg:** #2A7A7F (exakt den färgen)
4. **Default modell:** qwen1.7b
5. **API-nycklar:** Keychain (IKARUS_OPENROUTER_KEY etc)
6. **Kryptering:** ITSAppUsesNonExemptEncryption = false
7. **iCloud sync:** Trådar och inställningar
8. **Streaming:** Alla OpenRouter-svar via SSE
9. **Modell-ikoner:** Egna assets (claude, gemini, chatgpt, deepseek, qwen, grok, llama, kimi, minimax)
10. **Push till:** branch `Sonnet-5maj` när allt är klart

---

## HUR DU STARTAR EN NY SESSION

1. Läs denna fil (`SELF-INSTRUCTIONS.md`)
2. Läs `PROGRESS.md` i samma mapp för senaste status
3. Kolla vilken fas som är aktiv
4. Läs de specifika befintliga filerna för den fasen
5. Implementera, fil för fil
6. Uppdatera `PROGRESS.md` efter varje fil
7. När alla faser är klara: skapa branch `Sonnet-5maj` och pusha

---

## VIKTIGA KOMMANDON FÖR VARJE FAS

För att läsa en befintlig fil:
→ Använd `get_file_contents` med owner=Terrorbyte90, repo=Ikarus, path=...

För att skriva/uppdatera en fil:
→ Använd `push_files` (batch) eller `create_or_update_file` (enstaka)
→ **MÅSTE ha SHA för befintliga filer** — hämta SHA från `get_file_contents`-svaret

För att skapa branch:
→ Använd `create_branch` med branch=Sonnet-5maj, from_branch=main

---

## INSTRUKTION FÖR NÄSTA SESSION

Skriv följande i chatten:
> "Läs filen Ikarus/Guide/Sonnet-Plan/SELF-INSTRUCTIONS.md i repot Terrorbyte90/Ikarus och fortsätt projektet"

Detta är allt du behöver. Filen innehåller all kontext.
