# SELF-INSTRUCTIONS FÖR CLAUDE SONNET — IKARUS-PROJEKTET

> **LÄS DENNA FIL INNAN DU GÖR NÅGOT ANNAT.**
> Skriven av Claude Sonnet (5 maj 2026, session 1).
> Startkommando för nästa session:
> **"Läs filen `Ikarus/Guide/Sonnet-Plan/SELF-INSTRUCTIONS.md` i repot `Terrorbyte90/Ikarus` och fortsätt projektet"**

---

## VAR DU ÄR

- **Repo:** `Terrorbyte90/Ikarus` (GitHub)
- **Huvudbranch:** `main`
- **Slutmål:** Skapa branch `Sonnet-5maj` och pusha allt dit när klart
- **Xcode-projekt:** iOS SwiftUI-app, deployment target iOS 17.0+

---

## PROJEKTETS MÅL

Omarbeta Ikarus-appen så att:
1. Designen är **pixel-perfekt identisk med Perplexity-appen** (se skärmbilder i `Ikarus/Guide/Screenshots/`)
2. Appen heter **"Ikarus"** (aldrig "perplexity") — samma layout, teal-färg och typsnitt
3. AI-modellerna i listan nedan används korrekt
4. Allt är produktionsklart och kompilerar i Xcode

---

## HUR DU STARTAR EN NY SESSION (steg för steg)

1. Läs denna fil (`SELF-INSTRUCTIONS.md`)
2. Läs `Ikarus/Guide/Sonnet-Plan/PROGRESS.md` — kolla aktuell fas
3. Läs de befintliga Swift-filerna för aktiv fas (med `get_file_contents`)
4. Implementera fil för fil — hämta alltid SHA innan du uppdaterar en befintlig fil
5. Uppdatera `PROGRESS.md` efter varje fil
6. När ALLA faser klara: skapa branch `Sonnet-5maj`, pusha

**SHA-regel:** Innan du uppdaterar en befintlig fil, kör `get_file_contents` och notera SHA-fältet. Skicka det som `sha`-parameter i `create_or_update_file`.

---

## FAS-PLAN

### FAS 1 — Analys & Planering ✅ KLAR (5 maj 2026)
- [x] Läst User-blueprint.md (komplett designspec)
- [x] Läst README.md
- [x] Kartlagt AIModel.swift (18 modeller)
- [x] Kartlagt Services/ (10 filer)
- [x] Kartlagt Models/ (6 filer)
- [x] Skapade Sonnet-Plan/ mapp

### FAS 2 — Models & Intelligence (NÄSTA)
Filer att läsa och verifiera/uppdatera:
- [ ] `Ikarus/Models/AIModel.swift` — verifiera 18 modeller, slugs, priser
- [ ] `Ikarus/Models/Message.swift` — läs, lägg till thinking/attachments
- [ ] `Ikarus/Models/Thread.swift` — läs, verifiera
- [ ] `Ikarus/Models/Settings.swift` — läs, lägg till saknade settings
- [ ] `Ikarus/Models/CodeModels.swift` — läs, verifiera
- [ ] `Ikarus/Models/NewsArticle.swift` — läs, verifiera
- [ ] `Ikarus/Intelligence/SystemPrompts.swift` — skapa med 5 agent-prompts
- [ ] `Ikarus/Intelligence/AgentRouter.swift` — skapa, AUTO-routing
- [ ] `Ikarus/Intelligence/PromptIntelligence.swift` — skapa, klassificering
- [ ] `Ikarus/Intelligence/RepoIndexer.swift` — skapa, repo-indexering

### FAS 3 — App Entry & ContentView
- [ ] `Ikarus/App/IkarusApp.swift` — verifiera/uppdatera app entry
- [ ] `Ikarus/Views/ContentView.swift` — tab bar: Chat, Threads, + navigering

### FAS 4 — Chat-vyn (VIKTIGAST)
- [ ] `Ikarus/Views/Chat/ChatView.swift` — huvudvy med Chat/Code toggle
- [ ] `Ikarus/Views/Chat/ChatInputBar.swift` — input med +, modellbild, voice
- [ ] `Ikarus/Views/Chat/MessageBubble.swift` — markdown-rendering, code blocks
- [ ] `Ikarus/Views/Chat/ThinkingSteps.swift` — animerade tänkandesteg
- [ ] `Ikarus/Views/Chat/ModelSelectorSheet.swift` — bottom sheet modellväljare
- [ ] `Ikarus/Views/Chat/IkarusOrb.swift` — teal orb animation (tom chatt)

### FAS 5 — Thread-vyn
- [ ] `Ikarus/Views/Thread/ThreadListView.swift`
- [ ] `Ikarus/Views/Thread/ThreadCell.swift`

### FAS 6 — Discover-vyn
- [ ] `Ikarus/Views/Discover/DiscoverView.swift`
- [ ] `Ikarus/Views/Discover/NewsCard.swift`
- [ ] `Ikarus/Views/Discover/CategoryTabs.swift`
- [ ] `Ikarus/Views/Discover/FilterSheet.swift`

### FAS 7 — Settings-vyn
- [ ] `Ikarus/Views/Settings/SettingsView.swift`
- [ ] `Ikarus/Views/Settings/ModelSettingsView.swift`
- [ ] `Ikarus/Views/Settings/CostTrackingView.swift`
- [ ] `Ikarus/Views/Settings/MemorySettingsView.swift`

### FAS 8 — Ikarus Code
- [ ] `Ikarus/Views/Code/CodeView.swift`
- [ ] `Ikarus/Views/Code/GitHubSetupSheet.swift`
- [ ] `Ikarus/Views/Code/AgentChipBar.swift`
- [ ] `Ikarus/Views/Code/BuildStatusView.swift`

### FAS 9 — Voice Mode
- [ ] `Ikarus/Views/Voice/VoiceModeView.swift`

### FAS 10 — Memory System
- [ ] `Ikarus/Memory/MemorySystem.swift`
- [ ] `Ikarus/Memory/SessionManager.swift`
- [ ] `Ikarus/Memory/KnowledgeLoader.swift`

### FAS 11 — App Resources & Xcode Config
- [ ] Info.plist — ITSAppUsesNonExemptEncryption = false
- [ ] Modell-ikoner i Assets.xcassets

### FAS 12 — Slutsteg ⭐
- [ ] Skapa branch `Sonnet-5maj` från main
- [ ] Pusha allt till `Sonnet-5maj`
- [ ] Uppdatera PROGRESS.md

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

**DEFAULT MODELL: `qwen1.7b` (lokal)**

---

## AGENT-MODELLER (IKARUS CODE)

| Agent | Default-modell | SF Symbol |
|-------|---------------|-----------|
| AUTO (router) | Qwen3.6plus | `sparkles` |
| ARCHITECT | Qwen3.6plus | `building.columns` |
| CODER | Deepseek-v4-Flash | `chevron.left.forwardslash.chevron.right` |
| DEBUG | Deepseek-v4-Pro | `ant` |
| PLAN | Qwen3.6plus | `list.bullet.clipboard` |
| CHAT | Gpt-oss-120b | `bubble.left` |
| Repo-indexering | Qwen1.7B (lokal) | — |
| Prompt Intelligence | Gpt-oss-120b | — |

---

## DESIGN-SPECIFIKATION (KOMPRIMERAD)

### Färger
```
Bakgrund:       #F9F9F9
Vit yta:        #FFFFFF
Grå yta:        #F2F1EE  (settings, sheets)
Offset yta:     #E8E7E3  (stäng-knappar)
Teal accent:    #2A7A7F  ← EXAKT DENNA ALLTID
Text primär:    #1A1A1A
Text muted:     #8E8E93
Text faint:     #BCBCBE
Separator:      rgba(0,0,0,0.07)
Toggle off:     #D1D1D6
Toggle on:      #2A7A7F
Success:        #27AE60
Error:          #E53935
Warning:        #FF9500
```

### Typografi (SF Pro / System)
```
Nav titel:   17pt Semibold
Sektion:     16pt Semibold
Body:        16pt Regular, radavstånd 1.55×
Subtitel:    14pt Regular
Caption:     13pt Regular
Meta:        12pt Regular
Mono (kod):  14pt Monospaced
```

### Nyckelkomponenter

**ChatInputBar (floating card)**
- Bakgrund: #FFFFFF, radius: 24pt
- Shadow: 0 4px 20px rgba(0,0,0,0.08)
- Vänster: [+] [modell-cirkel 28pt]
- Höger: [focus-sliders] [mic] [voice TEAL #38686A]
- TextEditor: placeholder "Ställ en fråga..."

**ModelSelectorSheet (bottom sheet)**
- Bakgrund: #F2F1EE
- Spring: stiffness 300, damping 32
- Varje rad: ikon 28pt + namn (16pt semibold) + pris (13pt muted) + bock
- Max-badge: teal pill
- Thinking-toggle: visas om modellen stödjer thinking

**MessageBubble (AI-svar)**
- H2: 17pt bold, marginTop 16pt
- H3: 16pt semibold, marginTop 10pt
- Body: 16pt regular, radavstånd 1.55×
- Inline code: SF Mono 14pt, #F0EFEB bakgrund, radius 4pt
- Bullet: 7pt cirkel, indrag 18pt

**ThinkingSteps**
- Header: "N steg slutförda" + chevron
- Höger: "✦ Ikarus" badge (teal)
- Steg-ikon: arrow.2.squarepath, 18pt, #8E8E93
- Animerande: opacity pulse 0.4→1.0→0.4, 1.2s

**IkarusOrb (tom chatt)**
- Centrerad teal glänsande sfär
- Text: "Ikarus" under orben
- Rotation-animation: .linear(4.0).repeatForever

### Animationer
```
Bottom sheet öppna:  Spring(stiffness: 300, damping: 32)
Bottom sheet stänga: Spring(stiffness: 380, damping: 28)
Tab switch:          .easeInOut(0.2)
Thinking collapse:   .easeOut(0.25)
Chip select:         .easeInOut(0.15)
Agent switch:        Spring(stiffness: 380, damping: 28)
Orb rotation:        .linear(4.0).repeatForever
```

### NAMNBYTE: Perplexity → Ikarus
- "perplexity" → "Ikarus" ÖVERALLT
- "✳ perplexity" watermark → "✦ Ikarus"
- Start-skärm: stor "Ikarus" text centrerat
- SF Symbol för logga: `sparkles`

### Keychain-nycklar
```swift
"IKARUS_OPENROUTER_KEY"
"IKARUS_TAVILY_KEY"
"IKARUS_GITHUB_TOKEN"
"IKARUS_ELEVENLABS_KEY"
"IKARUS_GEMINI_KEY"
```

---

## PROJEKTSTRUKTUR (NULÄGE)

```
Ikarus/
├── App/
│   └── IkarusApp.swift           ← läs innan uppdatering
├── Models/
│   ├── AIModel.swift             ← 18 modeller, BRA
│   ├── CodeModels.swift
│   ├── Message.swift
│   ├── NewsArticle.swift
│   ├── Settings.swift
│   └── Thread.swift
├── Services/
│   ├── CostTrackerService.swift
│   ├── ElevenLabsService.swift
│   ├── GeminiService.swift
│   ├── GitHubService.swift
│   ├── KeychainService.swift
│   ├── LocalModelService.swift
│   ├── NewsGenerationService.swift
│   ├── OpenRouterService.swift
│   ├── StorageService.swift
│   └── TavilyService.swift
├── Intelligence/               ← troligen tom, skapa filer här
├── Memory/                     ← troligen tom, skapa filer här
├── Views/
│   ├── ContentView.swift       ← läs innan uppdatering
│   ├── Chat/                   ← läs alla innan uppdatering
│   ├── Code/
│   ├── Discover/
│   ├── Settings/
│   ├── Thread/
│   └── Voice/
├── Resources/
│   └── Assets.xcassets
└── Guide/
    ├── User-blueprint.md        ← KOMPLETT DESIGNSPEC (89KB)
    ├── Qwen-blueprint.md
    ├── README.md
    ├── Screenshots/
    └── Sonnet-Plan/             ← DENNA MAPP
        ├── SELF-INSTRUCTIONS.md (den här filen)
        ├── PROGRESS.md
        ├── DESIGN-SPEC.md
        └── ARCHITECTURE.md
```

---

## VIKTIGA REGLER

1. **Läs ALLTID befintlig fil med `get_file_contents` innan du skriver över den** — hämta SHA
2. **SHA MÅSTE skickas** för befintliga filer i `create_or_update_file`
3. **`push_files` skapar nya filer** utan att behöva SHA
4. **Appen heter "Ikarus"** — aldrig "perplexity" i UI-text
5. **Teal: #2A7A7F** — exakt denna färg alltid
6. **Default modell: qwen1.7b** (lokal, gratis)
7. **Streaming via SSE** för alla OpenRouter-svar
8. **iCloud sync** för trådar och inställningar
9. **Pusha till `Sonnet-5maj`** när allt är klart
10. **Uppdatera PROGRESS.md** efter varje fil

---

## SKÄRMBILDER REFERENS

Alla bilder: `Ikarus/Guide/Screenshots/`

| Bild | Innehåll |
|------|----------|
| IMG_1324.PNG | Huvudchattvyn (tom, start) |
| IMG_1325.PNG | Chattvyn med meddelanden |
| IMG_1338.PNG | Modellväljare bottom sheet |
| IMG_1339.PNG | Thinking steps expanded |
| IMG_1341.PNG | Trådar-vyn |
| IMG_1343.PNG | Inställningar-vyn |
| IMG_1344.PNG | Discover-vyn |
| IMG_1345.jpg | NewsCard expanded |
| IMG_1346.jpg | Filter sheet |
| IMG_1347.jpg | Ikarus Code / GitHub setup |
| IMG_1414.PNG | Settings: Modell-subview |
| IMG_1415.PNG | Settings: Anpassa-subview |
| IMG_1416.PNG | Settings: Minnen-subview |
| IMG_1462.PNG | Code view med agent chips |
| IMG_1469.PNG | Build status |
| IMG_1470.PNG | Voice mode |
| IMG_1471.PNG | Attachments |
| IMG_1472.PNG | Ikarus Code full |
| IMG_1641-1647.PNG | Detaljvyer |
| IMG_1746.PNG | Kostnadsvy |
| IMG_1747.PNG | Minnesvy |

---

## GITHUB MCP-KOMMANDON

```
Läs fil:        get_file_contents(owner, repo, path)
Skapa ny fil:   push_files(owner, repo, branch, files[], message)
Uppdatera fil:  create_or_update_file(owner, repo, path, content, message, branch, sha)
Skapa branch:   create_branch(owner, repo, branch, from_branch)
```

Repo: owner=Terrorbyte90, repo=Ikarus, branch=main (tills FAS 12)
