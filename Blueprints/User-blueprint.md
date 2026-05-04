# Ikarus — User Blueprint

## Översikt
Ikarus är en identisk kopia av Perplexity's app, byggd i SwiftUI för iOS.
Appen använder OpenRouter API för AI-modeller, Tavily för webbsökning,
GitHub för repo-integration, och ElevenLabs + Gemini för voice mode.

## Namn
**Ikarus** — inspirerat av den grekiska guden Ikaros.

## Centrala Vyer

### 1. Chattvy (Huvudvy)
- Toggle längst upp i mitten: "Chat" ↔ "Ikarus Code"
- Inmatningsfält i botten med:
  - + ikon (bifoga filer/bilder)
  - Cirkulär modellbild (tryck öppnar modellväljare)
  - Voice mode-knapp
- Modellväljare (bottom sheet) med alla tillgängliga modeller
- Svar renderas med tänkande-steg, markdown, code blocks, källor

### 2. Ikarus Code
- GitHub repo-anslutning (sheet vid aktivering)
- 5 agenter: Architect, Coder, Debug, Plan, Chat
- Auto-läge med intelligent routing
- Push-knapp, build-status, branch-info
- Separata code-trådar

### 3. Trådar (Historik)
- Sökfält, trådlista med titel + ingress + metadata
- Separata vyer för Chat vs Code-trådar

### 4. Upptäck (Nyheter)
- Qwen1.7B + Tavily genererar nyhetsartiklar
- "What, Context, Why, Impact, Next" struktur
- Kort med bilder, expanderbar inline

### 5. Inställningar
- Konto, Pro, tema, språk, röst
- Modellval (bild/video-generering)
- Minneshantering
- Kostnadsuppföljning

### 6. Voice Mode
- ElevenLabs TTS + Gemini STT
- Aktiveras från inputraden

## Modeller (via OpenRouter)

| Modell | OpenRouter Slug | Input ($/M tokens) | Output ($/M tokens) |
|--------|----------------|-------------------|---------------------|
| Qwen3.6 Plus | qwen/qwen3.6-plus | 0.40 | 1.20 |
| Claude Sonnet 4.6 | anthropic/claude-sonnet-4.6 | 3.00 | 15.00 |
| Claude Opus 4.7 | anthropic/claude-opus-4.7 | 15.00 | 75.00 |
| Gemini 3.1 Pro | google/gemini-3.1-pro | 1.25 | 5.00 |
| Gemini 3.1 Flash | google/gemini-3.1-flash | 0.30 | 1.20 |
| ChatGPT 5.5 | openai/gpt-5.5 | 2.50 | 10.00 |
| ChatGPT 5.4 | openai/gpt-5.4 | 2.00 | 8.00 |
| ChatGPT Nano | openai/gpt-oss-20b | 0.10 | 0.40 |
| Deepseek V4 Flash | deepseek/deepseek-v4-flash | 0.15 | 0.60 |
| Deepseek V4 Pro | deepseek/deepseek-v4-pro | 0.50 | 2.00 |
| GPT-OSS-120B | openai/gpt-oss-120b | 0.20 | 0.80 |
| GPT-OSS-20B | openai/gpt-oss-20b | 0.10 | 0.40 |
| MiniMax 2.7 | minimax/minimax-2.7 | 0.30 | 1.00 |
| Llama 4 Scout | meta-llama/llama-4-scout | 0.25 | 0.80 |
| Qwen3-14B | qwen/qwen3-14b | 0.15 | 0.50 |
| Kimi K2.6 | moonshot/kimi-k2.6 | 0.50 | 2.00 |
| Grok 4.1 Fast | xai/grok-4.1-fast | 0.50 | 2.00 |
| Apple On-Device | apple/on-device | 0.00 | 0.00 |
| Qwen1.7B (Lokal) | local/qwen1.7b | 0.00 | 0.00 |

## API-nycklar
Hämtas från Navi-v7 projektets nyckelring:
- OpenRouter API key
- Tavily API key
- GitHub token
- ElevenLabs API key
- Gemini API key

## Lagring
- iCloud (NSUbiquitousKeyValueStore + iCloud Documents)
- Lokalt (UserDefaults + FileManager)
- Trådar, minnen, inställningar, kostnader

## Design
- Bakgrund: #F9F9F9
- Primär färg: Teal #2A7A7F
- Vit bakgrund på kort: #FFFFFF
- Muted grå: #8E8E93
- Mörk text: #1A1A1A
- Rundade former, mjuka skuggor, minimalistiskt

## Default Modell
Qwen1.7B (lokal) som default i chatten.

## Encryption
Appen använder INGEN kryptering.
ITSAppUsesNonExemptEncryption = false i Info.plist.
