# IKARUS — IMPLEMENTATIONSPLAN & PROGRESS

> Uppdateras av Claude Sonnet efter varje fas/fil.

---

## STATUS: FAS 1 KLAR — 5 maj 2026

### FAS 1 — Analys & Planering ✅
- [x] Läst User-blueprint.md (89KB designspecifikation)
- [x] Läst README.md (arkitekturöversikt)
- [x] Läst AIModel.swift (18 modeller, slugs, priser verifierade)
- [x] Kartlagt Services/ (10 filer)
- [x] Kartlagt Models/ (6 filer)
- [x] Kartlagt Views/ struktur
- [x] Skapade Sonnet-Plan/ med SELF-INSTRUCTIONS.md och PROGRESS.md

---

## NÄSTA STEG: FAS 2 — Models & Core Services

### Att göra i FAS 2:
1. Läs Message.swift, Thread.swift, Settings.swift, CodeModels.swift
2. Verifiera/uppdatera modellerna
3. Skapa Intelligence/SystemPrompts.swift
4. Skapa Intelligence/AgentRouter.swift
5. Skapa Intelligence/PromptIntelligence.swift
6. Skapa Intelligence/RepoIndexer.swift

---

## FAS 3 — App Entry & ContentView
- Ej påbörjad

## FAS 4 — Chat-vyn
- Ej påbörjad

## FAS 5 — Thread-vyn
- Ej påbörjad

## FAS 6 — Discover-vyn
- Ej påbörjad

## FAS 7 — Settings-vyn
- Ej påbörjad

## FAS 8 — Ikarus Code
- Ej påbörjad

## FAS 9 — Voice Mode
- Ej påbörjad

## FAS 10 — Memory System
- Ej påbörjad

## FAS 11 — App Resources & Xcode Config
- Ej påbörjad

## FAS 12 — Branch & Push
- Ej påbörjad

---

## FILER SKRIVNA/UPPDATERADE

| Fil | Åtgärd | Status | Datum |
|-----|--------|--------|-------|
| Guide/Sonnet-Plan/SELF-INSTRUCTIONS.md | Skapad | ✅ | 5 maj 2026 |
| Guide/Sonnet-Plan/PROGRESS.md | Skapad | ✅ | 5 maj 2026 |
| Guide/Sonnet-Plan/DESIGN-SPEC.md | Skapad | ✅ | 5 maj 2026 |
| Guide/Sonnet-Plan/ARCHITECTURE.md | Skapad | ✅ | 5 maj 2026 |

---

## KÄNDA ISSUES / ATT TÄNKA PÅ

1. Alla befintliga Views-filer måste läsas INNAN de skrivs över
2. SHA måste hämtas för varje befintlig fil som ska uppdateras
3. Modell-ikoner (assets) måste skapas för: claude, gemini, chatgpt, deepseek, qwen, grok, llama, kimi, minimax
4. Memory/ mappen finns inte ännu — måste skapas
5. App/ mappen innehåll okänt — måste läsas
6. Supporting/ (Info.plist) okänt — måste kontrolleras
