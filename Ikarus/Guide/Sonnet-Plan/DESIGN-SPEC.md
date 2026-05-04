# IKARUS — DESIGN SPECIFIKATION

> Komprimerat utdrag ur User-blueprint.md.

---

## FÄRGER

```swift
struct IkarusColors {
    static let background    = Color(hex: "F9F9F9")
    static let surface       = Color(hex: "FFFFFF")
    static let surfaceGray   = Color(hex: "F2F1EE")
    static let surfaceOffset = Color(hex: "E8E7E3")
    static let teal          = Color(hex: "2A7A7F")  // PRIMÄR ACCENT
    static let tealDark      = Color(hex: "38686A")  // Voice-knapp
    static let textPrimary   = Color(hex: "1A1A1A")
    static let textMuted     = Color(hex: "8E8E93")
    static let textFaint     = Color(hex: "BCBCBE")
    static let success       = Color(hex: "27AE60")
    static let error         = Color(hex: "E53935")
    static let warning       = Color(hex: "FF9500")
    static let divider       = Color.black.opacity(0.07)
    static let border        = Color.black.opacity(0.08)
    static let toggleOff     = Color(hex: "D1D1D6")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a,r,g,b) = (255,(int>>8)*17,(int>>4&0xF)*17,(int&0xF)*17)
        case 6: (a,r,g,b) = (255,int>>16,int>>8&0xFF,int&0xFF)
        case 8: (a,r,g,b) = (int>>24,int>>16&0xFF,int>>8&0xFF,int&0xFF)
        default:(a,r,g,b) = (255,0,0,0)
        }
        self.init(.sRGB,red:Double(r)/255,green:Double(g)/255,blue:Double(b)/255,opacity:Double(a)/255)
    }
}
```

---

## TYPOGRAFI

```swift
extension Font {
    static let ikarusNavTitle    = Font.system(size: 17, weight: .semibold)
    static let ikarusSectionTitle = Font.system(size: 16, weight: .semibold)
    static let ikarusBody        = Font.system(size: 16, weight: .regular)
    static let ikarusSubtitle    = Font.system(size: 14, weight: .regular)
    static let ikarusCaption     = Font.system(size: 13, weight: .regular)
    static let ikarusMeta        = Font.system(size: 12, weight: .regular)
    static let ikarusMono        = Font.system(size: 14, weight: .regular, design: .monospaced)
}
```

---

## CHATINPUTBAR

```
╔══════════════════════════════════════╗
║ Ställ en fråga...                    ║
║──────────────────────────────────────║
║ [+] [●model]       [⊕] [🎤] [🔊teal] ║
╚══════════════════════════════════════╝
```

- Container: VStack, bakgrund #FFFFFF, radius 24pt
- Shadow: 0 4px 20px rgba(0,0,0,0.08)
- Padding: 16pt
- Vänster knappar: systemImage "plus" + modell-cirkel (28pt)
- Höger knappar: "slider.horizontal.3" + "mic" + "waveform" (teal #38686A)
- TextEditor: min 44pt, max 180pt, placeholder #BCBCBE

---

## MODEL SELECTOR SHEET

- Bakgrund: #F2F1EE, radius 20pt övre hörn
- Spring animation: stiffness 300, damping 32
- Handle: 4×36pt, #D1D1D6, radius 2pt, centrerat, 8pt top
- Titel: "Välj modell" 17pt Semibold, 20pt top
- Varje rad: HStack:
  - Modell-ikon: 28pt cirkel med bild
  - VStack: namn (16pt semibold) + pris (13pt muted)
  - Spacer
  - Om vald: checkmark.circle.fill, teal
  - Max-badge: "Max" pill, teal bakgrund, vit text 12pt
- Thinking-toggle: om supportsThinking == true
- Separator: 0.5pt, #D1D1D6

---

## MESSAGE BUBBLE (AI-svar)

- Inget bubble-skal — ren text på bakgrunden
- H2: 17pt Bold, #1A1A1A, marginTop 16pt
- H3: 16pt Semibold, marginTop 10pt
- Body: 16pt Regular, #1A1A1A, radavstånd 1.55×
- Inline code: SF Mono 14pt, #F0EFEB bakgrund, #333333 text, radius 4pt, padding 2×6pt
- Code block: #1A1A1A bakgrund, vit text, radius 8pt, språk-etikett uppe vänster
- Bullet: 7pt cirkel, #1A1A1A, indrag 18pt
- Numrerad lista: normal radavstånd, indrag 18pt
- Bild-bifogning: avrundad 12pt, max-höjd 240pt

---

## THINKING STEPS

```
[4 steg slutförda ∨]              [✦ Ikarus]
──────────────────────────────────────────
[↻] Analyserar texten och bilderna...
[↻] Identifierar layout-mönster...
[↻] Beskriver komponentstrukturer...
[↻] Sammanfattar designbeslut...
```

- Container: #FAFAFA bakgrund, radius 12pt, border rgba(0,0,0,0.06)
- Header-höjd: 44pt
- Header text: 15pt Medium, #1A1A1A
- Ikarus-badge: 14pt Medium, teal #2A7A7F, ingen bakgrund
- Steg-ikon: arrow.2.squarepath, 18pt, #8E8E93
- Steg-text: 16pt Regular, #3A3A3C
- Animerande steg: opacity 0.4→1.0→0.4, 1.2s
- Kollapsad: bara header visas
- Expanderad: klickbart chevron.down / chevron.right

---

## THREAD CELL

```
[Titelrad 16pt semibold truncated]              >
[Ingresstext 14-15pt muted, max 2 rader]         
[🕐 2m]  [✦ Djupgående Forskning]       [···]
```

- Padding: 16pt H, 14pt V
- Titel: 16pt Semibold, 1 rad, truncated
- Ingress: 14pt Regular, #8E8E93, max 2 rader
- Tid: 13pt, #BCBCBE, systemImage "clock"
- Research-badge: "✦ Djupgående Forskning" pill, teal/10% bakgrund, teal text
- Ellipsis: systemImage "ellipsis", #BCBCBE
- Separator: hela bredden 0.5pt #D1D1D6

---

## DISCOVER VIEW

- Sticky header: sökfält + filter-knapp
- Sticky category tabs: horisontell scroll
- Full-bleed artikel-bild: 16:9
- Ikarus-watermark: "✦ Ikarus" uppe till höger på bild
- Expanderbart inline-läge (ingen modal)
- Fullständig artikel visar: rubrik (22pt Bold) + datum + hela texten

---

## SETTINGS VIEW

- Modal sheet från botten
- Bakgrund: #F2F1EE
- Vita kort (radius 12pt) med separator-rader
- Toggle: teal on, #D1D1D6 off
- Subviews: Modell, Anpassa, Minnen, Kostnad, Konto

---

## IKARUS CODE

- Header toggle: "Chat ◯ | Code <>" (teal aktiv)
- GitHub Setup Sheet: spring animation, repo-URL-input
- Agent chips (horisontell scroll):
  [AUTO ✦] [Architect] [Coder] [Debug] [Plan] [Chat]
- Aktiv chip: teal bakgrund, vit text
- Branch-pill: systemImage "arrow.branch" + branch-namn
- Push-status: systemImage "arrow.up.circle" + status-text
- Build-status-rad: systemImage + status (Running/Success/Failed)
- Kod-output: monospace scroll area

---

## VOICE MODE

- Full-screen overlay
- Stor teal pulsande cirkel (animerad)
- "Lyssnar..." / "Bearbetar..." / "Talar..." status
- ElevenLabs TTS: IKARUS_ELEVENLABS_KEY
- Gemini STT: IKARUS_GEMINI_KEY
- Stäng: X-knapp uppe höger

---

## NAVIGERING

- Tab 1: Chat (default)
- Tab 2: Trådar
- Header vänster: Initialbokstav-cirkel → Settings sheet
- Header mitten: Chat | Code segmented control
- Header höger: Discover-knapp → DiscoverView
