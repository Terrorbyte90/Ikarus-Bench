# SELF-INSTRUCTIONS FÖR CLAUDE SONNET — IKARUS

> **⚠️ DU ÄR CLAUDE SONNET. INTE QWEN. INTE NÅGON ANNAN MODELL.**
> **LÄS DENNA FIL HELT INNAN DU GÖR NÅGOT.**
> **STÄLL INGA FRÅGOR. BÖRJA ARBETA DIREKT FRÅN AKTUELL FAS.**

---

## VIKTIGT: CACHE-PROBLEM

När du listar mappar med `get_file_contents` — **använd alltid `ref: refs/heads/main`** för att undvika cachade gamla svar. Annars kan du se en gammal version av repot.

Exempel:
```
get_file_contents(owner="Terrorbyte90", repo="Ikarus", path="Ikarus/Guide", ref="refs/heads/main")
```

---

## VAR DU ÄR

- **Repo:** `Terrorbyte90/Ikarus` (GitHub, privat)
- **Huvudbranch:** `main`
- **Slutmål:** Omarbeta hela appen → skapa branch `Sonnet-5maj` → pusha allt
- **Plattform:** iOS SwiftUI-app, Xcode, deployment target iOS 17.0+

---

## PROJEKTETS MÅL

Gör appen identisk med Perplexity-appen i DESIGN (se skärmbilder), men:
- Appen heter **Ikarus** (aldrig "perplexity" i UI)
- Teal-färg: **#2A7A7F** exakt
- Logga: SF Symbol `sparkles` + texten "Ikarus"
- AI-modeller: exakt de 18 som listas nedan
- Default modell: **qwen1.7b** (lokal)

---

## STARTA-PROTOKOLL (FÖR VARJE NY SESSION)

**GÖR DESSA STEG I ORDNING — INGA AVVIKELSER:**

1. Läs `Ikarus/Guide/Sonnet-Plan/PROGRESS.md` (ref: refs/heads/main) — se aktuell fas
2. Läs de befintliga Swift-filerna för aktiv fas
3. Implementera, en fil i taget
4. Uppdatera `PROGRESS.md` efter varje fil
5. Vid slutet: skapa branch `Sonnet-5maj`, pusha

**INGA FRÅGOR. INGA FÖRSLAG. KODA DIREKT.**

---

## NUVARANDE STATUS (uppdateras i PROGRESS.md)

Se `Ikarus/Guide/Sonnet-Plan/PROGRESS.md` för exakt status.

---

## FAS-PLAN

### FAS 1 — Analys & Planering ✅ KLAR
- Sonnet-Plan/ skapad med denna fil + PROGRESS + DESIGN-SPEC + ARCHITECTURE

### FAS 2 — Models & Intelligence ⏳ NÄSTA

Filer att läsa (med get_file_contents + ref:refs/heads/main), sedan uppdatera:

```
Ikarus/Models/AIModel.swift
Ikarus/Models/Message.swift
Ikarus/Models/Thread.swift
Ikarus/Models/Settings.swift
Ikarus/Models/CodeModels.swift
Ikarus/Models/NewsArticle.swift
```

Filer att SKAPA (intelligence-lagret):
```
Ikarus/Intelligence/SystemPrompts.swift
Ikarus/Intelligence/AgentRouter.swift
Ikarus/Intelligence/PromptIntelligence.swift
Ikarus/Intelligence/RepoIndexer.swift
```

### FAS 3 — App Entry & ContentView
```
Ikarus/App/IkarusApp.swift          (läs + uppdatera)
Ikarus/Views/ContentView.swift      (läs + uppdatera)
```

### FAS 4 — Chat-vyn (VIKTIGAST — börja här om du hoppar)
```
Ikarus/Views/Chat/ChatView.swift         (läs + omarbeta)
Ikarus/Views/Chat/ChatInputBar.swift     (läs + omarbeta)
Ikarus/Views/Chat/MessageBubble.swift    (läs + omarbeta)
Ikarus/Views/Chat/ThinkingStepsView.swift (läs + omarbeta)
Ikarus/Views/Chat/ModelSelectorSheet.swift (läs + omarbeta)
Ikarus/Views/Chat/IkarusOrb.swift        (skapa)
```

### FAS 5 — Thread-vyn
```
Ikarus/Views/Thread/ThreadListView.swift  (skapa)
Ikarus/Views/Thread/ThreadCell.swift      (skapa)
```

### FAS 6 — Discover-vyn
```
Ikarus/Views/Discover/DiscoverView.swift  (skapa)
Ikarus/Views/Discover/NewsCard.swift      (skapa)
Ikarus/Views/Discover/CategoryTabs.swift  (skapa)
Ikarus/Views/Discover/FilterSheet.swift   (skapa)
```

### FAS 7 — Settings-vyn
```
Ikarus/Views/Settings/SettingsView.swift      (skapa)
Ikarus/Views/Settings/ModelSettingsView.swift (skapa)
Ikarus/Views/Settings/CostTrackingView.swift  (skapa)
Ikarus/Views/Settings/MemorySettingsView.swift (skapa)
```

### FAS 8 — Ikarus Code
```
Ikarus/Views/Code/CodeView.swift         (skapa)
Ikarus/Views/Code/GitHubSetupSheet.swift (skapa)
Ikarus/Views/Code/AgentChipBar.swift     (skapa)
Ikarus/Views/Code/BuildStatusView.swift  (skapa)
```

### FAS 9 — Voice Mode
```
Ikarus/Views/Voice/VoiceModeView.swift   (skapa)
```

### FAS 10 — Memory System
```
Ikarus/Memory/MemorySystem.swift    (skapa)
Ikarus/Memory/SessionManager.swift  (skapa)
Ikarus/Memory/KnowledgeLoader.swift (skapa)
```

### FAS 11 — App Resources & Xcode Config
- Info.plist: ITSAppUsesNonExemptEncryption = false
- Modell-ikoner i Assets.xcassets

### FAS 12 — Slutsteg ⭐
```
create_branch(owner="Terrorbyte90", repo="Ikarus", branch="Sonnet-5maj", from_branch="main")
push_files(... branch="Sonnet-5maj" ...)
```

---

## AI-MODELLER (ALLA 18)

| ID | Namn | OpenRouter Slug | In $/M | Out $/M | Thinking | Pro | Max | Local |
|----|------|-----------------|--------|---------|----------|-----|-----|-------|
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

**DEFAULT: qwen1.7b**

---

## AGENT-MODELLER (IKARUS CODE)

| Agent | Default | SF Symbol |
|-------|---------|----------|
| AUTO | qwen/qwen3.6-plus | sparkles |
| ARCHITECT | qwen/qwen3.6-plus | building.columns |
| CODER | deepseek/deepseek-v4-flash | chevron.left.forwardslash.chevron.right |
| DEBUG | deepseek/deepseek-v4-pro | ant |
| PLAN | qwen/qwen3.6-plus | list.bullet.clipboard |
| CHAT | openai/gpt-oss-120b | bubble.left |
| Repo-index | local/qwen1.7b | — |
| PromptIntel | openai/gpt-oss-120b | — |

---

## DESIGN (REFERENS — se DESIGN-SPEC.md för fullständig version)

### Färger
```
Background:  #F9F9F9
Surface:     #FFFFFF
Sheet:       #F2F1EE
Offset:      #E8E7E3
Teal:        #2A7A7F  ← ALLTID EXAKT DENNA
TealDark:    #38686A  (voice-knapp)
TextPrimary: #1A1A1A
TextMuted:   #8E8E93
TextFaint:   #BCBCBE
Divider:     rgba(0,0,0,0.07)
ToggleOff:   #D1D1D6
```

### Nyckelregler
- ChatInputBar: vit, radius 24pt, shadow 0 4px 20px rgba(0,0,0,0.08)
- Vänster: [+ plus] [modell-cirkel 28pt med modellikon]
- Höger: [slider.horizontal.3] [mic] [waveform TEAL]
- ModelSelectorSheet: #F2F1EE, Spring(300, 32)
- MessageBubble: ingen bubbla — ren text
- ThinkingSteps: header "N steg slutförda ∨" + "✦ Ikarus" badge
- IkarusOrb: teal glänsande sfär + "Ikarus" text under

---

## BEFINTLIGA FILER I REPOT (senaste status)

```
Ikarus/Models/
  AIModel.swift, CodeModels.swift, Message.swift,
  NewsArticle.swift, Settings.swift, Thread.swift

Ikarus/Services/
  CostTrackerService.swift, ElevenLabsService.swift,
  GeminiService.swift, GitHubService.swift,
  KeychainService.swift, LocalModelService.swift,
  NewsGenerationService.swift, OpenRouterService.swift,
  StorageService.swift, TavilyService.swift

Ikarus/Views/
  ContentView.swift
  Chat/: ChatInputBar.swift, ChatView.swift,
         MessageBubble.swift, ModelSelectorSheet.swift,
         ThinkingStepsView.swift
  Code/: (troligen tom)
  Discover/: (troligen tom)
  Settings/: (troligen tom)
  Thread/: (troligen tom)
  Voice/: (troligen tom)

Ikarus/Intelligence/: troligen tom
Ikarus/Memory/: troligen tom
Ikarus/App/: IkarusApp.swift
```

**Läs alltid med ref:refs/heads/main innan du uppdaterar!**

---

## KEYCHAIN-NYCKLAR
```
IKARUS_OPENROUTER_KEY
IKARUS_TAVILY_KEY
IKARUS_GITHUB_TOKEN
IKARUS_ELEVENLABS_KEY
IKARUS_GEMINI_KEY
```

---

## SKÄRMBILDER (Ikarus/Guide/Screenshots/)

```
IMG_1324.PNG  → Startvyn (tom chatt, IkarusOrb)
IMG_1325.PNG  → Chatt med meddelanden
IMG_1338.PNG  → ModelSelectorSheet
IMG_1339.PNG  → ThinkingSteps expanded
IMG_1341.PNG  → ThreadListView
IMG_1343.PNG  → SettingsView
IMG_1344.PNG  → DiscoverView
IMG_1345.jpg  → NewsCard expanded
IMG_1346.jpg  → FilterSheet
IMG_1347.jpg  → Ikarus Code / GitHub Setup
IMG_1414.PNG  → Settings: Modell
IMG_1415.PNG  → Settings: Anpassa
IMG_1416.PNG  → Settings: Minnen
IMG_1462.PNG  → CodeView med AgentChips
IMG_1469.PNG  → BuildStatus
IMG_1470.PNG  → VoiceMode
IMG_1471.PNG  → Attachments
IMG_1472.PNG  → Ikarus Code full
IMG_1746.PNG  → Kostnadsvy
IMG_1747.PNG  → Minnesvy
```

---

## GITHUB MCP API

```
Läs fil:       get_file_contents(owner, repo, path, ref="refs/heads/main")
Skapa ny:      push_files(owner, repo, branch, files[], message)
Uppdatera:     create_or_update_file(owner, repo, path, content, message, branch, sha)
Skapa branch:  create_branch(owner, repo, branch="Sonnet-5maj", from_branch="main")
```

**owner="Terrorbyte90", repo="Ikarus"**

---

## REGEL #1

> **INGA FRÅGOR. INGA FÖRSLAG. INGA MENYER.**
> Läs PROGRESS.md → se aktuell fas → kör direkt.
> Rapportera vad du gör, inte vad du KAN göra.
