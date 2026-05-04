# IKARUS — DESIGN SPECIFIKATION

> Extrakt från User-blueprint.md för snabb referens.
> Uppdateras inte — se User-blueprint.md för fullständig spec.

---

## TEMA & FÄRGER

```swift
// IkarusTheme.swift
struct IkarusTheme {
    // Bakgrunder
    static let background = Color(hex: "F9F9F9")     // Huvudbakgrund
    static let surface = Color(hex: "FFFFFF")         // Kort, input
    static let surfaceGray = Color(hex: "F2F1EE")    // Settings, sheets
    static let surfaceOffset = Color(hex: "E8E7E3")  // Stäng-knappar
    
    // Accent
    static let teal = Color(hex: "2A7A7F")           // Primär accent
    
    // Text
    static let textPrimary = Color(hex: "1A1A1A")
    static let textMuted = Color(hex: "8E8E93")
    static let textFaint = Color(hex: "BCBCBE")
    
    // Semantiska
    static let success = Color(hex: "27AE60")
    static let error = Color(hex: "E53935")
    static let warning = Color(hex: "FF9500")
    
    // Separatorer
    static let divider = Color.black.opacity(0.07)
    static let border = Color.black.opacity(0.08)
    
    // Toggles
    static let toggleOff = Color(hex: "D1D1D6")
}
```

---

## TYPOGRAFI

```swift
extension Font {
    // Rubriker (vyer)
    static let ikarusNavTitle = Font.system(size: 17, weight: .semibold)
    
    // Rubriker (sektioner)
    static let ikarusSectionTitle = Font.system(size: 16, weight: .semibold)
    
    // Brödtext
    static let ikarusBody = Font.system(size: 16, weight: .regular)
    
    // Subtitel
    static let ikarusSubtitle = Font.system(size: 14, weight: .regular)
    
    // Etikett
    static let ikarusCaption = Font.system(size: 13, weight: .regular)
    
    // Metadata
    static let ikarusMeta = Font.system(size: 12, weight: .regular)
    
    // Monospace (kod)
    static let ikarusMono = Font.system(size: 14, weight: .regular, design: .monospaced)
}
```

---

## KOMPONENTER

### Header (NavigationBar)
```
[Vänster: Initial "S"]  [Mitten: Chat ✦ | Code <>]  [Höger: Avatar/Discover]
```
- Initial-cirkel: 36pt, bakgrund #F0F0F0, kant 1pt rgba(0,0,0,0.08)
- Segment: kapselform, #F0F0F0 bakgrund, aktiv: vit + shadow
- Discover-avatar: cirkulär, 36pt, foto

### ChatInputBar (floating card)
```
╔════════════════════════════════════╗
║ Ställ en fråga...                  ║
║─────────────────────────────────── ║
║ [+] [✦]          [⊕] [🎤] [🔊]   ║
╚════════════════════════════════════╝
```
- Bakgrund: #FFFFFF
- Shadow: 0 4px 20px rgba(0,0,0,0.08)
- Radius: 24pt
- Padding: 16pt
- Vänster knappar: +, modell-ikon (cirkel 28pt med modellbild)
- Höger knappar: focus (sliders), mic, voice (TEAL bakgrund #38686A)

### ModelSelectorSheet (bottom sheet)
- Bakgrund: #F2F1EE
- Spring animation: stiffness 300, damping 32
- Varje rad: modell-ikon (28pt) + namn (16pt semibold) + pris (13pt muted) + bock om vald
- Max-badge: teal #2A7A7F, vit text, pill
- Thinking-toggle: om modellen stödjer thinking

### MessageBubble — AI-svar
- Bakgrund: vit/benvit
- H2: 17pt bold, #1A1A1A, 16pt margin ovan
- H3: 16pt semibold, #1A1A1A, 10pt margin ovan
- Body: 16pt regular, #1A1A1A, radavstånd 1.55×
- Inline code: SF Mono 14pt, #F0EFEB bakgrund, #333 text, 4pt radius
- Bullet: solid 7pt cirkel, #1A1A1A, indraga 18pt från kant

### ThinkingSteps
```
[4 steg slutförda ∨]                    [✦ Ikarus]
──────────────────────────────────────────────────
[⟲] Analyserar texten och bilderna...
[⟲] Identifierar layout-mönster...
[⟲] Beskriver komponenternas struktur...
[⟲] Sammanfattar designbeslut...
```
- Header: 15pt Medium, #1A1A1A
- Ikarus-badge höger: 14pt Medium, teal #2A7A7F
- Steg-ikon: arrow.2.squarepath, 18pt, #8E8E93
- Steg-text: 16pt Regular, #3A3A3C
- Animerande steg: opacity pulse 0.4→1.0→0.4, 1.2s

### ThreadCell
```
Titelrad (16pt semibold)...
Ingress-text (14-15pt muted)...
[🕐 2m]   [✦ Djupgående Forskning]     [···]
```

### Inställningar
- Modal sheet från botten
- Bakgrund: #F2F1EE
- Vita kort (radius 12pt) med separator-rader
- Toggle: teal aktiv, #D1D1D6 inaktiv

### DiscoverView
- Sticky header + sticky kategori-tabs
- Full-bleed bilder (16:9)
- Perplexity-watermark → **Ikarus-watermark** (✦ Ikarus)
- Expanderat inline-läge

### Ikarus Code
- Toggle: teal aktiv, #D1D1D6 inaktiv
- GitHub Setup Sheet: spring animation
- Agent chips: [AUTO ✦] [Architect] [Coder] [Debug] [Plan] [Chat]
- Branch-pill + push-status-pill
- Build-status-rad

---

## ANIMATIONER

| Animation | Typ | Värden |
|-----------|-----|--------|
| Bottom sheet öppna | Spring | stiffness: 300, damping: 32 |
| Bottom sheet stänga | Spring | stiffness: 380, damping: 28 |
| Tab switch | .easeInOut(duration: 0.2) | - |
| Thinking collapse | .easeOut(duration: 0.25) | max-height |
| Chip select | .easeInOut(duration: 0.15) | bakgrundsfärg |
| Agent switch | Spring | stiffness: 380, damping: 28 |
| Orb rotation | .linear(duration: 4.0).repeatForever | kontinuerlig |
| Push-puls | @keyframes scale(1.0→1.04→1.0) | var 10:e sek |

---

## NAMNBYTET: PERPLEXITY → IKARUS

Ändra ALLTID:
- "perplexity" → "Ikarus"
- "perplexity pro" → "Ikarus" (stor, centrerad på start-skärmen)
- "✳ perplexity" watermark → "✦ Ikarus"
- Ikarus-asterisk/stjärna: använd SF Symbol `sparkles` som Ikarus-logga

---

## RÖSTLÄGE (VoiceMode)
- Aktiveras via voice-knappen (teal) i inputraden
- ElevenLabs TTS: hämta API-nyckel från Keychain `IKARUS_ELEVENLABS_KEY`
- Gemini STT: hämta API-nyckel från Keychain `IKARUS_GEMINI_KEY`
- Modell: kontrollera `GeminiService.swift` för vilken Gemini-modell som används

---

## KEYCHAIN-NYCKLAR

```swift
// KeychainService.swift — dessa nycklar SKA finnas
struct KeychainKeys {
    static let openRouter = "IKARUS_OPENROUTER_KEY"
    static let tavily = "IKARUS_TAVILY_KEY"
    static let github = "IKARUS_GITHUB_TOKEN"
    static let elevenLabs = "IKARUS_ELEVENLABS_KEY"
    static let gemini = "IKARUS_GEMINI_KEY"
}
```
