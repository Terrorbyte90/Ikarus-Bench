Vi ska göra en identisk kopia av perplexity's app fast med openrouter api. Och GitHub integrering och lagring via iCloud samt lokalt. 

Appen ska heta Ikarus

Den skall ha en central chattvy. 
Med en toggle längst upp i mitten där man växlar mellan chat och "Ikarus Code" 

En + ikon i textrutan där man kan bifoga filer, bilder etc. 

Och bredvid den så ska det vara en cirkel och i den cirkeln så skall det vara en bild på vald modell. T.ex ChatGPT, Gemini, Claude etc. Dessa vill jag ha så att dem ser ut som de riktiga bilderna för respektive modell. 
När man trycker på den så ska man få fram en modellväljare och då skall det finnas följande modeller 

Qwen3.6plus
Claude sonnet 4.6
Claude opus 4.7 
Gemini 3.1 pro 
Gemini 3.1 flash 
ChatGPT (senaste två flaggskepp) 5,5? 5,4?
Senaste chatgpt nano modellen
Deepseek v4-flash
Deepseek-v4-pro
Gpt-oss-120b
Gpt-oss-20b
Minimax 2.7
Llama 4 scout
Qwen3-14b
Kimi k2.6
Grok 4.1 fast 
Apple-on-device (apple foundation) 
Qwen1.7B (ligger i navi-v7 på iCloud, kopiera in den i projektet) 

Vi kör webbsökning via Tavily
GitHub integrerat 

Uppe åt höger så finns en ikon och den skall ta användaren till en nyhetsvy. 
(Discover/upptäck) 
I den vyn så skall våran lokala modell Qwen1.7B leta upp info online via Tavily och skriva artiklarna själv, likt en reporter. 
Systemet den ska skriva i skall vara "What, context, why, impact, next" 

Man ska se fina kort med bilder på och nyheten kortfattat under. På max 3-4 rader. Trycker man på card så kommer hela nyheten fram, expanderas. 

Api keys etc finns i Navi-v7 projektet för Tavily, GitHub, Gemini och ElevenLabs och openrouter. I nyckelring eller vad det heter. 

Det finns en mapp med bilder på hämtade filer. Mappen heter "Roo" kolla dessa så ser du exakt design på allt. Och det kommer även en förklaring här nedan. 

Vi ska också ha ett voice mode som aktiveras när användaren trycker på voice mode knappen i textrutan. Då skall ElevenLabs och Gemini finnas. (Kolla hur dessa funkar i navi-v7 på iCloud. Samt vilken modell av Gemini det skall vara. ) 



### 1. Övergripande layout & Tema
*   **Bakgrundsfärg:** Mycket ljust grå eller benvit (t.ex. `#F9F9F9` eller `Color.gray.opacity(0.05)`).
*   **Designspråk:** Minimalistiskt, rundade former (pills/capsules), mjuka skuggor.
*   **Font:** Systemets standard sans-serif (t.ex. San Francisco på iOS).

### 2. Header (Toppnavigering)
Placerad högst upp under statusbaren. Består av tre delar fördelade horisontellt (t.ex. `HStack` med `Spacer` emellan):
*   **Vänster (Initial-ikon):** 
    *   Cirkulär knapp.
    *   Ljusgrå bakgrund med en tunn kant.
    *   Text "S" i mitten (mörkgrå färg, medium fontvikt).
*   **Mitten (Segmenterad kontroll):** 
    *   Kapselformad (Capsule) med ljusgrå bakgrund (`#F0F0F0`).
    *   Innehåller två ikoner.
    *   Den vänstra ikonen (Perplexity-stjärnan/asterisken) är aktiv: Har en vit kapselbakgrund med en väldigt mjuk, subtil droppskugga för att visa att den är vald.
    *   Den högra ikonen är en standardvy/chatt-ikon med lämplig ikon för att symbolisera kodning utan bakgrundsfyllning. (Växlar man till denna så kommer man till Ikaros Code) 
*   **Höger (Nyheter/upptäck):** 
    *   Cirkulär bild (avatar) med ett nyhetsfoto 
Trycker man på denna så kommer man till nyheter/upptäck.

### 3. Huvudinnehåll (Mitten)
Centrerat både vertikalt och horisontellt på skärmen.
*   **Text:** "perplexity pro"
*   **Stil:** 
    *   Font: System sans-serif.
    *   Vikt: Regular eller Light.
    *   Storlek: Stor (ca 28–32 pt).
*   **Färgsättning:**
    *   "perplexity" är mörkgrå/nästan svart (`#1E1E1E`).
    *   "pro" har en ljusare grå färg, alternativt en lägre opacitet (t.ex. `Color.black.opacity(0.5)`), vilket skapar en subtil kontrast till huvudordet. Ingen direkt linjebrytning, orden står på samma rad med ett normalt mellanslag.

### 4. Inmatningsfält (Botten)
Ett flytande kort (floating card) fäst nära botten av skärmen.
*   **Kortets design:**
    *   Kapsel/rundad rektangel med stor hörnradie (ca 24–30 pt).
    *   Vit bakgrund (`#FFFFFF`).
    *   Subtil droppskugga (svag svart opacitet med blur för att få det att lyfta från bakgrunden).
    *   Inre padding runt hela innehållet (ca 16 pt).
*   **Inre layout (Vertikal - VStack):**
    *   **Övre raden:** 
        *   Texten "Ställ en fråga..." placerad till vänster.
        *   Fontstorlek: ca 16 pt, färg: mellangrå (`#8E8E93` eller liknande).
    *   **Undre raden (HStack, under texten):**
        *   *Vänstra gruppen:* Två cirkulära knappar med ljusgrå bakgrund (`#F2F2F2`) och mörkgrå ikoner.
            1. En plus-ikon (`+`).
            2. En Perplexity-stjärna/asterisk-ikon.
        *   *Spacer* i mitten för att trycka isär grupperna.
        *   *Högra gruppen:* Tre cirkulära knappar.
            1. Fokus-ikon (reglage/sliders), ljusgrå bakgrund, mörkgrå ikon.
            2. Mikrofon-ikon, ljusgrå bakgrund, mörkgrå ikon.
            3. Röst/Ljudvågs-ikon: Denna sticker ut. Den har en mörkgrön/teal bakgrund (t.ex. `#38686A` eller liknande mörk cyan/grön färg) och en vit ikon (ljudvågor).

**Tips till DeepSeek:** Be den använda standard SF Symbols (eller Material Icons beroende på plattform) för ikonerna: `plus`, `sparkles` (eller liknande custom-ikon), `slider.horizontal.3`, `mic`, och `waveform`.

Modellväljaren (Bottom Sheet)
Trycka på stjärnikonen bredvid "+" öppnar ett sheet nedifrån med en mjuk spring-animation . Innehåller exakt de modeller vi redan har i appen

Ingen model routing — du väljer manuellt genom att klicka på en modell. Bockmarkeringen visas bredvid den valda modellen.
Premium animerad orb (ersätter snurraren)
En teal sfär med roterande aurora-ringar i två lager, ett pulsande glansljus och en subtil djupgradient. Ser lyxig och levande ut utan att vara distraherande .
"perplexity pro" med glans
•	"perplexity" har ett glidande glasreflexljus (gloss sweep) som sveper förbi med jämna intervall
•	"pro" har ett animerat shimmer-gradientflöde i silver/teal som kontinuerligt rör sig

Precis — modellerna i sheetens lista ska **inte** hårdkodas i gränssnittet. Istället ska de hämtas dynamiskt från appens befintliga modell-lista.

Här är beskrivningen att ge till DeepSeek:

***

## Instruktion till DeepSeek: Modellväljaren

### Datakälla
**Hårdkoda INTE modellerna i vyn.** Modellväljaren ska läsa in modellerna från appens **redan befintliga modell-array/lista** — samma källa som används på andra ställen i appen idag. Det kan t.ex. vara:

```swift
// Exempel i Swift — använd appens befintliga modell-array
let models: [AIModel] = ModelManager.shared.availableModels
```
```kotlin
// Exempel i Kotlin
val models = viewModel.availableModels.collectAsState()
```

### Vad varje modell-objekt behöver exponera
Modell-sheetens UI behöver bara följande fält från varje modell-objekt:

| Fält | Typ | Beskrivning |
|---|---|---|
| `id` | String | Unikt ID, används för att markera vald modell |
| `name` | String | Visningsnamn, t.ex. "Claude Sonnet 4.6" |
| `subtitle` | String? | Valfri undertext, t.ex. "Anthropic's senaste modell" |
| `supportsThinking` | Bool | Om "Med tänkande"-toggle ska visas |
| `isPro` / `isMax` | Bool | Om `max`-badge ska visas |
| `iconName` | String | Namn på SF Symbol eller appens egna ikon-asset |

### Val-state
Den aktuellt valda modellen sparas i **samma state/ViewModel** som redan hanterar vald modell i appen — inget nytt state behövs.

### Ingen model routing
Appen ska **inte** ha automatisk routing eller byta modell i bakgrunden. Användaren väljer alltid modell manuellt i detta sheet.

Nu har jag sett alla bilder tydligt. Det är skärmdumpar av **Perplexity-svaren i chatten** — alltså hur AI:ns svar renderas typografiskt i appen. Här är en fullständig nedbrytning för DeepSeek:

***

## Typografi & Struktur — AI-svarets rendering

### Övergripande typografi
- **Font:** Systemets standard sans-serif — **SF Pro Text** på iOS / **Roboto** på Android
- **Bakgrund på svarsytan:** Vit/benvit (`#FFFFFF` eller `#FAFAF8`)
- **Brödtextstorlek:** ca **16–17 pt**, Regular weight, radavstånd ca **1.55×**
- **Textfärg (brödtext):** Mörkgrå, nästan svart — `#1A1A1A` eller `#222222`
- **Maxbredd:** Texten fyller hela kortets bredd med sidmarginaler på ca **20 pt**

***

### Rubrikstruktur (`##` / numrerade sektioner)

| Element | Storlek | Vikt | Färg | Marginal ovan |
|---|---|---|---|---|
| **H2-rubrik** (t.ex. "1. Övergripande layout & Tema") | ~17 pt | **Bold (700)** | `#1A1A1A` | 16 pt |
| **H3 / underrubrik** (t.ex. "Vänster (Initial-ikon):") | ~16 pt | **Semibold (600)** | `#1A1A1A` | 10 pt |
| **Brödtext** | ~16 pt | Regular (400) | `#1A1A1A` | 4 pt |

- Rubriker har **ingen understrykning**, **ingen linje** under sig
- Rubriken och dess tillhörande innehåll hålls tätt ihop — större luft **ovan** rubriken än **under**

***

### Listor (bullet-punkter)

- **Yttre lista:** Stora bullets (- ), storlek ~7 pt solid cirkel, färg `#1A1A1A`
- **Inre lista (nästlad):** Mindre cirkelns bullet (◦ eller –), indrag ca **16 pt** från vänsterkant
- **Numrerad lista:** `1.` `2.` i Regular weight, siffran följd av punkt och space — justerad med texten
- **Radavstånd mellan punkter:** ca **6–8 pt** gap
- **Ingen vertikal linje** till vänster om listor (inte Notion-stil)
- Bullet-punktens text börjar ca **18 pt** in från kortets vänsterkant

***

### `Inline code` / monospace-text

Tydligt synbart i bilderna — t.ex. `#F2F2F2`, `HStack`, `Color.black.opacity(0.5)`, `slider.horizontal.3`:

- **Font:** Monospace — `SF Mono` (iOS) / `Roboto Mono` (Android)
- **Storlek:** Något mindre än brödtexten, ca **14–14.5 pt**
- **Bakgrund:** Ljusgrå pill/capsule — `#F0EFEB` eller `rgba(0,0,0,0.06)`
- **Textfärg:** Mörkgrå, lätt distinkt från omgivande text — `#333333`
- **Padding:** ca `2 pt` vertikalt, `5 pt` horisontellt
- **Border-radius:** ca `4–5 pt` (lätt rundad, inte pill-form)
- **Ingen border/kant** — enbart bakgrundsfärgen skiljer den ut

***

### Fet text (`**Bold**` inline)

- T.ex. **"Tips till DeepSeek:"**, **"Kortets design:"**, **"Färgsättning:"**
- Samma font och storlek som omgivande brödtext (~16 pt)
- Vikt: **Bold (700)** — tydlig kontrast mot Regular-texten
- Ingen färgskillnad, ingen bakgrund — enbart vikten markerar det

***

### Kursiv text (`*Italic*` inline)

- T.ex. *Spacer*, *Högra gruppen:*
- Samma storlek som brödtexten
- Stil: **Italic** — SF Pro Text Italic
- Ingen färgskillnad från omgivande text

***

### Strukturell layout på svarskort

```
[Svarskort — vit bakgrund, rundade hörn ca 16 pt]
  ├── Toppsektionen: liten grå text "1 steg slutfört ›"  (~12 pt, muted, tappbar)
  │    + Perplexity-ikon (liten, teal, höger)
  ├── Brödtext / rubriker / listor (scroll)
  │    ├── H2-rubriker: Bold, 17 pt
  │    ├── Bullets: Regular, 16 pt, nästlade med indrag
  │    └── Inline code: Mono, 14 pt, grå bakgrund
  └── Bottomfältet:
       ├── Ikoner: dela, regenerera, kopiera, källor-räknare ("□ 1 källa")
       └── Allt i muted grå (~#8E8E93), ikonstorlek ~18 pt
```

***

Nu ser jag båda komponenterna kristallklart. Här är den exakta nedbrytningen för DeepSeek:

***

## 1. Bilagor-knappen (kollapsad & expanderad)

### Kollapsad state — pill-knapp i chattbubblan

Visas **inne i användarens meddelandebubbla**, längst ned till höger i bubblan:[1]

- **Form:** Kapselformad pill (`border-radius: full`)
- **Bakgrund:** Ljusgrå, lätt genomskinlig — `#EFEFED` eller `rgba(0,0,0,0.07)`
- **Border:** Subtil tunn kant `rgba(0,0,0,0.08)`, 1 pt
- **Ikon:** 📎 gem-klämma (paperclip), SF Symbol `paperclip`, ca **14 pt**, färg `#555` mörkgrå
- **Text:** `"8 bilagor"` — Regular, ca **14 pt**, `#333`
- **Pil:** Liten chevron ned `˅`, ca **11 pt**, muted grå, **16 pt** gap från texten
- **Padding:** ca `6 pt` vertikalt, `12 pt` horisontellt
- **Position:** Flödar naturligt som en inline-element i slutet av bubbelns innehåll, med ca `6 pt` marginal ovan

### Expanderad state — dropdown lista

När man trycker öppnas en **floating lista** som overlay ovanpå chattflödet, med mjuk fade+slide-animation:[1]

- **Kortets bakgrund:** Vit `#FFFFFF`, border-radius `16 pt`, box-shadow `0 8px 32px rgba(0,0,0,0.12)`
- **Kortets bredd:** ca samma bredd som meddelandebubblan, max `320 pt`
- **Varje rad:**
  - **Ikon:** Bildikon (fyrkant med berg-symbol inuti), SF Symbol `photo`, ca **18 pt**, mörkgrå `#555`
  - **Text:** Filnamn t.ex. `"IMG_1754.jpeg"` — Regular, **16 pt**, `#1A1A1A`
  - **Padding per rad:** `14 pt` vertikalt, `16 pt` horisontellt
  - **Separator:** Subtil `1 pt` linje `rgba(0,0,0,0.06)` mellan rader
- **Scroll:** Listan är scrollbar om det finns fler filer än ca 6 synliga
- **Stängning:** Tryck utanför stänger dropdownen med fade-out

***

## 2. Tänkande-processen (Thinking / Steps)

Den viktigaste och mest distinkta komponenten — visas **ovanför** AI:ns faktiska svar.[2][3]

### Header-raden — "4 steg slutförda ∨"

```
[vänster]  "4 steg slutförda  ∨"          [höger] ✳ perplexity
```

- **"4 steg slutförda"** — font: system sans-serif, **~15 pt**, **Medium (500)** weight, färg `#1A1A1A`
- **"∨" chevron** — liten nedåtpil direkt efter texten, `10–11 pt`, `#555`, med `4 pt` gap — anger att listan är expanderad/kollapsbar
- **Perplexity-logotyp** (höger): asterisk-ikon + text `"perplexity"`, ca **14 pt**, Medium, färg `#1A1A1A` — detta är ett märke/badge för vilken AI som svarat
- **Bakgrund på header:** Benvit/off-white `#F8F7F4`, ingen synlig border
- **Padding:** `12 pt` vertikalt, `0` horisontellt (full bredd)

### Steg-lista (expanderad vy)

Varje "tänkande-steg" visas som en rad med ikon + text:[3]

**Ikon (vänster):**
- Storlek: ca `18×18 pt`
- Utseende: Tvåpilar i cirkel / refresh-ikon — SF Symbol `arrow.2.squarepath` eller liknande process-ikon
- Färg: Muted grå `#8E8E93`
- Vertikal position: centrerad mot textens första rad

**Text (höger om ikon):**
- Font: System sans-serif, `SF Pro Text`
- Storlek: **~16 pt**
- Vikt: **Regular (400)**
- Färg: Muted mörkgrå `#3A3A3C` — lite ljusare än brödtexten (`#1A1A1A`), tydlig kontrast men inte "aktiv"
- Radbrytning: texten kan bryta till rad 2 med samma indrag som rad 1 (ikon-bredd + gap = ca `26 pt` indraget)
- **Radavstånd:** ca `1.4×`

**Layout per steg:**
```
[ikon 18pt]  [14pt gap]  [text, 16pt Regular, muted]
                         [eventuell rad 2, indraget under ikon+gap]
```

**Avstånd mellan stegen:** ca `16 pt` vertikalt (generöst luftigt)

**Exempel på text i stegen:**
> "Analyserar texten och bilderna för att beskriva strukturen, font, storlek och layout"

**Avslutning:** Ingen linje eller divider under sista steget — direkt övergång (med ca `20 pt` luft) till AI:ns faktiska svar

### Kollapsad state
- Hela steg-listan försvinner
- Kvar är bara header-raden med `"∨"` → blir `"›"` (chevron höger) för att indikera att det finns steg att expandera
- Animation: `max-height` collapse med `ease-out`, ca `250ms`

### Under tänkandet (live/loading state)
- Den aktiva raden har en **subtil pulsande opacity-animation** på sin ikon (0.4 → 1.0 → 0.4), loop, `1.2s ease-in-out`
- Texten skrivs in progressivt (streaming)
- Steg som är klara tappar animationen och får normal muted-grå ikon




Tråd-vyn (historik) 

Perfekt, bilden är nu analyserad. Här är den fullständiga nedbrytningen för DeepSeek:

***

## Tråd-vyn ("Trådar") — Fullständig beskrivning

### Övergripande layout & bakgrund
- **Bakgrundsfärg:** Vit `#FFFFFF` — ren, ingen texture
- **Scrollriktning:** Vertikal, hela listan är scrollbar
- **Ingen separator/linje** mellan sektioner — luft separerar elementen[1]

***

### 1. Header (Toppraden)

Tre element i en horisontell rad (`HStack`), sidmarginaler ca **20 pt**:

| Position | Element | Stil |
|---|---|---|
| **Vänster** | Kugghjulsikon (inställningar) | SF Symbol `gearshape`, ca **22 pt**, färg `#1A1A1A`. Cirkulär tryckyta, ingen bakgrund |
| **Mitten** | ID-text `"s54xksdn7y72470"` | Monospace eller system, **15 pt**, Regular, `#1A1A1A`, centrerad |
| **Höger** | Pil höger `→` | SF Symbol `arrow.right`, ca **20 pt**, `#1A1A1A`. Cirkulär tryckyta |

- **Vertikal padding** under statusbaren: ca **12 pt**
- ID-texten är en delning/export-länk — den ska vara tappbar

***

### 2. Sökfält — "Sök trådar"

- **Form:** Kapselformad (pill), `border-radius: full`
- **Bakgrund:** Ljusgrå `#F2F1EE`
- **Höjd:** ca **40 pt**
- **Sidmarginaler:** ca **16 pt** från skärmkanter
- **Ikon:** Förstoringsglasikon SF Symbol `magnifyingglass`, **15 pt**, muted grå `#8E8E93`, **10 pt** gap till texten
- **Placeholder-text:** `"Sök trådar"` — Regular, **15 pt**, muted grå `#8E8E93`
- **Margin under:** ca **16 pt** ner till första tråd-raden

***

### 3. Tråd-lista — Varje cell

Varje tråd är en **touchbar/cell** utan synlig bakgrund eller border i default-state. Layout är en `VStack` med tre zoner:[1]

#### Zon A — Titel (användarens fråga)
- **Font:** System sans-serif, **SF Pro Text**
- **Storlek:** **16 pt**
- **Vikt:** **Semibold (600)**
- **Färg:** `#1A1A1A`
- **Radbrytning:** max **2 rader**, trunkeras med `"…"` om längre
- **Radavstånd:** `1.3×`

#### Zon B — Förhandsvisning (AI:ns svar-ingress)
- **Font:** System sans-serif, SF Pro Text
- **Storlek:** **14–15 pt**
- **Vikt:** Regular (400)
- **Färg:** Muted mörkgrå `#555555` eller `#666666`
- **Radbrytning:** max **2 rader**, trunkeras med `"…"`
- **Margin ovan:** ca **3 pt** under titeln

#### Zon C — Metadata-raden (botten)
Horisontell rad med ikon + tidstämpel, och ev. ett badge:

- **Klockikon:** SF Symbol `clock`, ca **12 pt**, färg muted `#8E8E93`
- **Tidstämpel-text:** `"2m"`, `"40m"`, `"6h"`, `"14h"` — Regular, **13 pt**, `#8E8E93`, **4 pt** gap från ikon
- **Djupgående Forskning-badge** (visas endast på vissa trådar):
  - Ikon: liten teal asterisk/spark `✳` SF Symbol `sparkles`, **11 pt**, teal `#2A7A7F`
  - Text: `"Djupgående Forskning"` — Regular, **12–13 pt**, teal `#2A7A7F`
  - Ingen bakgrund, inget ramverk — bara ikon + text med `6 pt` gap, i teal
  - Visas **16 pt** till höger om tidstämpeln
- **Margin ovan:** ca `5 pt` under förhandsvisningen

#### Tre-punktsmenyn (`···`)
- Placerad **längst upp till höger** på varje cell, vertikalt centrerad mot titeln
- SF Symbol `ellipsis`, **18 pt**, `#8E8E93`
- Tryckyta ca `36×36 pt`
- **Margin höger:** ca **4 pt** från skärmkanten

#### Avstånd mellan tråd-celler
- Vertikal luft mellan sista metadataraden på en cell och titeln på nästa: ca **20–22 pt**
- **Ingen separator-linje** — enbart whitespace delar cellerna åt

***

### 4. Bottom Tab Bar (delvis synlig — exkludera "Utrymmen")

Bara **"Trådar"**-fliken beskrivs (Utrymmen exkluderas per din instruktion):

- **Bakgrund:** Vit `#FFFFFF`, subtil topborder `rgba(0,0,0,0.08)` 1 pt
- **"Trådar"-tab:**
  - Ikon: SF Symbol `line.3.horizontal` (tre horisontella linjer), **22 pt**
  - Text: `"Trådar"` — **11 pt**, Medium, teal `#2A7A7F` (aktiv färg)
  - Ikon också i teal `#2A7A7F` när aktiv
  - Padding: ca **8 pt** ovan ikon, **4 pt** mellan ikon och text

- **Ny tråd-knapp** (höger i tab bar, pen-ikon):
  - SF Symbol `pencil.and.outline` eller `square.and.pencil`, **22 pt**, `#1A1A1A`
  - Ingen label-text under ikonen



Inställningar 

Nu har jag analyserat alla vyer. Här är den fullständiga beskrivningen:

***

## Inställnings-vyn — Fullständig beskrivning för DeepSeek

> **Implementeringsnotering:** Använd appens befintliga logik och inställningsdata. Det som beskrivs nedan är **utseende och struktur**, inte ny funktionalitet.

***

### Presentation — Hur vyn öppnas
- Presenteras som ett **modal sheet** som glider upp nedifrån (iOS `UISheetPresentationController` / `.sheet`)
- **Bakgrund:** Ljusgrå `#F2F1EE` — inte vit, en grad mörkare än skärmens bakgrund
- **Border-radius topp:** ca `22 pt`
- Hela vyn är **scrollbar** vertikalt[1]

***

### Header
- **"✕"-knapp** (stäng): vänster, cirkulär `32×32 pt`, bakgrund `#E8E7E3`, ikon SF Symbol `xmark` **14 pt**, `#1A1A1A`
- **Titel "Inställningar"**: centrerad, **17 pt**, Semibold (600), `#1A1A1A`
- Ingen höger-knapp i headern
- Padding under header till innehåll: **20 pt**

***

### Kontorad (direkt under header)

```
[Avatar cirkel 52pt]  [Användarnamn]
                      [Hantera konto]
```

- **Avatar:** Cirkel `52×52 pt`, bakgrund `#E0DED9`, text initial "S", **22 pt**, Semibold, `#555`
- **Användarnamn:** `"s54xksdn7y72470"`, **16 pt**, Semibold (600), `#1A1A1A`
- **"Hantera konto":** `14 pt`, Regular, teal `#2A7A7F` — tappbar länk
- Vertikal stack, gap `2 pt` mellan namn och länk
- **Marginal under kontoraden:** `24 pt` före första sektionen

***

### Rad-typer & visuellt system

Det finns fyra typer av rader. Alla har **sidmarginaler 20 pt**, höjd ca **50–54 pt**, och en **1 pt separator** `rgba(0,0,0,0.07)` längst ner (utom sista raden i en grupp):

| Typ | Exempel | Höger element |
|---|---|---|
| **Navigeringsrad** `›` | Anpassa, Ordrar | Chevron `›`, `#BCBCBE`, 14 pt |
| **Toggle-rad** | Inkognitoläge, Pushnotiser | iOS-toggle (se nedan) |
| **Värde + nav** | Perplexity Pro, Kartleverantör | Muted-text + chevron |
| **Notis-dot** | Uppgifter | Liten teal-punkt `•` 8 pt + chevron |

**Radtypografi:**
- **Etikett-text:** **16 pt**, Regular (400), `#1A1A1A`
- **Värde-text** (t.ex. "Prenumererar", "Apple Kartor"): **16 pt**, Regular, muted `#8E8E93`
- **Ikon vänster:** SF Symbol, ca **18–20 pt**, muted `#555555`, `16 pt` gap till texten

**Toggle-design:**
- Aktiv (på): teal `#2A7A7F`, knob vit
- Inaktiv (av): `#D1D1D6`, knob vit
- Storlek: `51×31 pt` (standard iOS)

***

### Sektionsstruktur & innehåll

Grupper av rader samlas i **vita kort** (`#FFFFFF`, border-radius `12 pt`, ingen border — enbart bakgrundsskillnad mot sidans `#F2F1EE`). Sidmarginaler på korten: **16 pt**.

#### Grupp 1 — Konto & Pro
```
[toggle]  Inkognitoläge                          [toggle av]
[ikon]    Perplexity Pro              Prenumererar ›
[ikon]    Användning och krediter                      ›
[ikon]    Ordrar                                       ›
```

#### Grupp 2 — Utseende & Modeller
```
[ikon]    Tema & appikon                               ›
[ikon]    Bildgenereringsmodell                        ›
[ikon]    Videogenereringsmodell                       ›   ← LÄGG TILL (se nedan)
```

#### Grupp 3 — Språk & Röst
```
[ikon]    Appspråk                                     ›
[ikon]    Röst & språk                                 ›
```

#### Grupp 4 — Personalisering
```
[ikon]    Anpassa                                      ›
[ikon]    Tvåfaktorsautentisering                      ›
[ikon]    Uppgifter                               • ›
[toggle]  Pushnotiser                         [toggle på]
[ikon]    Kartleverantör               Apple Kartor ›
[ikon]    Anslutningar                                 ›
```

#### Sektionsetikett "Hjälp & Support" (ingen grupp-bakgrund)
- **Text:** `13 pt`, Regular, muted `#8E8E93`, vänsterjusterad, `20 pt` padding ovan/nedan
- Rader utan ikon, bara text: `16 pt`, Regular, `#1A1A1A`
```
Kom igång
Pro Search
Hjälp & FAQ
```

#### Sektionsetikett "Följ oss"
```
X                                                      ›
Discord                                                ›
```

***

### Subvy: Bildgenereringsmodell[2]

**➡️ Instruktion:** Använd appens befintliga bildgenereringsmodell-lista. Utseendet nedan ska användas.

- **Presentation:** Push-navigation (ej modal) — `←` bakåt-knapp vänster, titel centrerad
- **Titel:** `"Bildgenereringsmodell"`, **17 pt**, Semibold, `#1A1A1A`
- **Bakgrund:** `#F2F1EE`
- **Modell-kort:** Ett enda vitt kort (`#FFFFFF`, radius `12 pt`, margin `16 pt`) som innehåller ALLA modeller med separatorer emellan

**Varje modell-rad:**
- **Namn:** `16 pt`, Semibold (600), `#1A1A1A`
- **Undertext:** `14 pt`, Regular, muted `#8E8E93`, `2 pt` under namnet
- **Vald rad:** Teal bock `✓` SF Symbol `checkmark`, `18 pt`, `#2A7A7F`, höger
- **`max`-badge:** Teal bakgrund `#2A7A7F`, vit text `"max"`, `11 pt`, Bold, padding `2×7 pt`, radius full — visas på Pro-modeller
- Ingen ikon till vänster på modellraderna — bara text + ev. badge + ev. bock

***

### Subvy: Videogenereringsmodell ← NY

**Instruktion:** Implementera identiskt med Bildgenereringsmodell-vyn ovan, men:
- **Titel:** `"Videogenereringsmodell"`
- **Ikon i inställningslistan:** SF Symbol `video` eller `play.rectangle`
- Använd appens befintliga videogenereringsmodell-lista (samma mönster som bildmodeller)
- Stöd samma `max`-badge och bock-logik

***

### Subvy: Anpassa[3][4]

**Sektionsrubrik-stil** (fristående, ovanför grupp-kort):
- `16 pt`, **Semibold (600)**, `#1A1A1A`, vänsterjusterad, `16 pt` margin-left, `20 pt` margin-top

**Textfält (Ditt yrke / Anpassade instruktioner):**
- Kapsel/rundad rektangel, radius `12 pt`, bakgrund `#FFFFFF`
- Placeholder: `16 pt`, Regular, `#BCBCBE`
- Padding: `14 pt` vertikalt, `16 pt` horisontellt

**Preferenser för svar** (grupp-kort med rader):
- Rad: text vänster `16 pt` Regular + värde höger `16 pt` muted + chevron

**Minnes-sektionen** (inuti Anpassa, grupp-kort):
```
[Referenssökningsbibliotek]  [toggle på]
Låt appen använda tidigare sökningar vid besvarande.

[Referens sparade minnen]    [toggle på]  
Låt appen spara och använda minnen. Inkognito-sökningar lagras aldrig.

[Redigera dina minnen]                    ›
```
- **Rad-titel:** `16 pt`, Semibold (600), `#1A1A1A`
- **Beskrivningstext:** `13 pt`, Regular, muted `#8E8E93`, `3 pt` under titeln, max `60 ch` bredd

***

### Subvy: Minnen (Redigera dina minnen)[5][6]

- **Titel:** `"Minnen"`, **17 pt**, Semibold, centrerad
- **`···`-knapp** höger: SF Symbol `ellipsis`, `20 pt` — öppnar action sheet med "Radera alla"
- **Bakgrund:** `#F5F4F0`

**"Radera alla"-state** (när `···` tryckts):[6]
- Header ersätts av en kapsel-pill centrerad: 🗑️ röd sopkorg-ikon + text `"Radera alla"` i **röd** `#E53935`, **17 pt**, Semibold
- Pill-bakgrund: `#FFFFFF`, radius full, subtil shadow

**Minnes-kort (varje minnesenhet):**
```
[KATEGORI • datum]                           [···]
Minnestexten visas här i full bredd, 
kan vara flera rader.
─────────────────────────── (separator)
```
- **Kategori-label:** `11 pt`, **Bold (700)**, VERSALER, muted `#8E8E93`, letter-spacing `0.6 pt`
- **Datumtext:** `11 pt`, Regular, `#8E8E93`, med `" · "` separator mellan kategori och datum
- **Minnes-text:** `16 pt`, Regular (400), `#1A1A1A`, radavstånd `1.5×`, full bredd
- **`···`-knapp:** höger om kategori-raden, `#BCBCBE`
- **Separator:** `1 pt`, `rgba(0,0,0,0.07)`, full bredd
- **Vertikal luft** mellan separator och nästa kategorilabel: `16 pt`


Nu har jag alla vyer analyserade. Här är den fullständiga beskrivningen:

***

## Upptäck-vyn — Fullständig beskrivning för DeepSeek

> **Implementeringsnotering:** Nyheternas innehåll och datakälla kommer från appens befintliga struktur och API. Det som beskrivs nedan är **enbart utseende, layout och interaktionsmönster**.

***

### Presentation — Hur vyn öppnas
- Standard push-navigation från tab-baren eller `←`-knapp tillbaka
- **Bakgrund:** Vit `#FFFFFF`
- Hela vyn är **vertikalt scrollbar** — headern och kategori-tabben är **sticky** (följer med vid scroll)

***

### 1. Header (Sticky)

Tre element i horisontell rad, sidmarginaler **16 pt**:

| Position | Element | Stil |
|---|---|---|
| **Vänster** | `←` bakåt-pil | SF Symbol `chevron.left`, **20 pt**, `#1A1A1A`, tryckyta `44×44 pt` |
| **Mitten** | `"Upptäck"` | **17 pt**, Semibold (600), `#1A1A1A`, centrerad |
| **Höger** | Sök + Filter (två ikoner) | Se nedan |

**Höger-ikoner** (horisontell stack, gap `8 pt`):
- **Sök:** SF Symbol `magnifyingglass`, **20 pt**, `#1A1A1A`, cirkulär tryckyta `40×40 pt`
- **Filter/justeringsreglage:** SF Symbol `slider.horizontal.3` eller `line.3.horizontal.decrease`, **20 pt**, `#1A1A1A`, cirkulär tryckyta `40×40 pt` — öppnar flödes-inställnings-sheetet
- Ingen bakgrund eller border på ikonerna

**Separator under header:** `1 pt`, `rgba(0,0,0,0.08)` — synlig vid scroll[1]

***

### 2. Kategori-tab-rad (Sticky, under header)

Horisontell **scroll-rad** (swipebar), inga sidmarginaler — löper full bredd med **16 pt** padding-left vid start:

- **Tab-höjd:** ca **40 pt** inklusive underline
- **Gap mellan tabs:** **20 pt**
- **Separator under hela raden:** `1 pt`, `rgba(0,0,0,0.08)`

**Aktiv tab:**
- Text: **15 pt**, Semibold (600), teal `#2A7A7F`
- **Underline-indikator:** `2 pt` solid teal `#2A7A7F`, bredd = textens bredd, `border-radius: 1 pt`, sitter vid tabens nederkant — animeras med spring när man byter tab

**Inaktiv tab:**
- Text: **15 pt**, Regular (400), muted `#8E8E93`
- Ingen underline

**Tabs i ordning (synliga exempel):**
1. `För dig` ← Aktiv
2. `Toppnyheter`
3. `Tech & Science`
4. `Business` (delvis synlig — scrollbar)
5. … fler kategorier

***

### 3. Nyhets-feed — Kortlayout

Flödet är en **vertikal lista** med kort. Inget mellanrum/bakgrund mellan korten — de "nuddar" varandra med en separator. Sidmarginaler: **0 pt** (korten går kant-till-kant).[1]

***

#### Kort-typ A: Stort bildkort (Primärt / Featured)

Det första kortet i flödet är alltid ett stort Featured-kort:

**Bildsektion:**
- Bild: **full bredd** (kant till kant), aspect ratio `16:9` ungefär, höjd ca **250–270 pt**
- `border-radius`: `0` (inga rundade hörn — full bleed)
- **Perplexity-watermark** nere till höger i bilden:
  - `✳ perplexity`-logga (asterisk-ikon + text), vit, **13 pt**, Regular
  - Subtil mörkare gradient i bildens nederkant: `linear-gradient(transparent, rgba(0,0,0,0.3))` ca `60 pt` höjd, för att watermark ska synas

**Textsektion** (nedanför bilden, padding `16 pt` sidor):
- **Rubrik:** `18 pt`, Bold (700), `#1A1A1A`, max **3 rader**, trunkeras med `"…"`, radavstånd `1.3×`
- **Ingress:** `15 pt`, Regular (400), `#555555`, max **2 rader**, trunkeras med `"… "` + länktexten `"Visa mer"` direkt inline
  - `"Visa mer"` är Bold (700), `#1A1A1A` — inte teal/blå, inte understruken
- **Vertikalt gap** rubrik → ingress: `6 pt`

**Metadata-rad** (under ingress, padding `16 pt` sidor, `10 pt` ovan):
- **Vänster:** `"för 3 tim sedan"` — `13 pt`, Regular, `#8E8E93`
- **Höger (HStack, gap `16 pt`):**
  - 🎧 `"Lyssna"` — SF Symbol `headphones`, `14 pt`, `#555`, text `"Lyssna"` `14 pt` Regular `#555`, gap `4 pt`
  - Vertikal separator `|`, `1 pt`, `#D1D1D6`, höjd `16 pt`
  - ↑ Dela-ikon: SF Symbol `square.and.arrow.up`, `18 pt`, `#555`
  - `···` Mer-ikon: SF Symbol `ellipsis`, `18 pt`, `#555`

**Separator under kort:** `1 pt`, `rgba(0,0,0,0.07)`, full bredd[1]

***

#### Kort-typ B: Kompakt bildkort (Övriga i flödet)

Exakt samma struktur som Typ A **utom**:
- Bilden är fortfarande full bredd, aspect ratio `16:9`, men kan vara **kortare** ca `200 pt`
- Ingen förändring i typografi[1]

***

### 4. Expanderat artikel-läge (inline, ej ny vy)[2]

När användaren trycker på ett kort *i flödet* expanderas det **inline i samma scroll** (inte en ny skärm). Hela artikeln visas direkt i feeden:

**Rubrik (expanderad):**
- **20 pt**, Bold (700), `#1A1A1A`, full bredd utan trunkering, radavstånd `1.3×`
- **Ingen bild** visas i expanderat läge — enbart text

**Ingress-paragraf:**
- `16 pt`, Regular (400), `#1A1A1A`, radavstånd `1.5×`, full bredd

**Bullet-lista (AI-sammanfattning):**
- Varje punkt börjar med `•` (standard bullet), `#1A1A1A`
- **Brödtext per punkt:** `15–16 pt`, Regular, `#1A1A1A`, radavstånd `1.5×`
- **Fetstilta termer** inuti text: Semibold/Bold, `#1A1A1A`
- **Kurs-chip** (inline, t.ex. `▼ 0,52 %`):
  - Bakgrund: ljust rosa/rött `#FDECEA`
  - Text: röd `#E53935`, **13 pt**, Medium
  - Padding: `2×6 pt`, radius `4 pt`
  - Visas inline i texten med `4 pt` horisontellt gap
- **Källchip** (inline, t.ex. `cnbc +1`):
  - Bakgrund: ljusgrå `#F0EFED`
  - Text: `#555555`, **12 pt**, Regular
  - Padding: `2×6 pt`, radius `4 pt`
  - `+1` = ytterligare källa, visas direkt i chipet
  - **Gap** från föregående text: `6 pt`

**Knappar (under bulletlistan):**

Horisontell stack, gap `12 pt`, vänsterjusterad, padding-top `16 pt`:

- **"Följdfråga":**
  - Bakgrund `#F0EFED`, radius full (pill)
  - Liten ikon vänster: abstrakt tråd-ikon (som Perplexity-loggan fast mini), teal, `14 pt`
  - Text `"Följdfråga"` — `15 pt`, Regular (400), `#1A1A1A`
  - Padding: `10×16 pt`
- **"Fullständig rapport":**
  - Bakgrund `#F0EFED`, radius full (pill)
  - Ikon vänster: SF Symbol `doc.text`, `14 pt`, `#555`
  - Text `"Fullständig rapport"` — `15 pt`, Regular (400), `#1A1A1A`
  - Padding: `10×16 pt`

**Footer i expanderat läge:**
- `✳ perplexity`-logga vänster: asterisk-ikon teal `#2A7A7F` + text `"perplexity"` — `14 pt`, Regular, `#1A1A1A`
- Höger: 🎧 `"Lyssna"` + dela-ikon `↑` + `···`
- Hela footern: `16 pt` padding sidor, `12 pt` padding vertikalt, ingen separator ovan[2]

***

### 5. Flödes-inställnings-sheet (Filter-knappen)[3][4]

Öppnas som **modal bottom sheet** som glider upp. Scrollbar. Bakgrund `#F2F1EE`.

**Header på sheetet:**
- **"✕"** cirkulär knapp, vänster, `32×32 pt`, bakgrund `#E8E7E3`, ikon `xmark` **14 pt**
- Ingen titel i headern — titeln visas som brödtext nedan

**Titel-block** (under header, padding `20 pt` sidor):
- **Rubrik:** `"Hjälp oss finjustera ditt flöde"` — **22 pt**, Bold (700), `#1A1A1A`
- **Undertext:** `"Tryck på ett ämne en gång för att se det mer. Tryck igen för att se det mindre."` — **15 pt**, Regular, `#555555`, radavstånd `1.4×`
- Gap rubrik → undertext: `6 pt`

**"Anpassa"-textfält:**
- Label `"Anpassa"` — **15 pt**, Semibold (600), `#1A1A1A`, `20 pt` margin-top
- Textfält: kapsel-form, bakgrund `#FFFFFF`, radius `12 pt`, höjd `46 pt`
- Placeholder `"Berätta vad du vill se…"` — `15 pt`, Regular, `#BCBCBE`
- `+`-ikon höger i fältet: **20 pt**, `#BCBCBE`

**Sektions-kategorier (ämnesgrupper):**

Varje grupp har:
- **Kategori-rubrik** (t.ex. `"Politics"`, `"Tech & Science"`): **15 pt**, **Bold (700)**, `#1A1A1A`, `20 pt` margin-top, `8 pt` margin-bottom
- **Chip-rad:** Wrapping layout (`flexWrap`), horisontell radgap `8 pt`, vertikal radgap `8 pt`

**Chip-stilar (två states):**

| State | Bakgrund | Text | Border | Prefix |
|---|---|---|---|---|
| **Inaktivt** | `#E8E7E3` | `#1A1A1A`, **15 pt**, Regular | Ingen | Ingen |
| **Aktivt / valt** | Teal `#2A7A7F` | Vit `#FFFFFF`, **15 pt**, Regular | Ingen | `"+ "` prefix |

- Chip padding: `10×16 pt`
- Border-radius: **full** (pill)
- Transition vid tryck: bakgrundsfärg animeras `150ms ease-in-out`
- Chip med delvis synlighet längst ner (fade-effect) = sheetet är scrollbart[3]

**Kategorier som visas (exempel, implementera med appens befintliga lista):**

```
Politics:         World Affairs, US Politics, Europe, Asia, Middle East,
                  Latin America, Africa, Elections, Government, Military, Geopolitics

Tech & Science:   Tech, Science, Big Tech, AI, Startups, Robotics,
                  Medical, Electronics, Energy, Agriculture, Climate, Environment,
                  Nuclear, Space, Programming…

Lifestyle:        Travel, Fashion, Outdoor, Parenting, Cooking, Education,
                  Wellness, Interior Design, DIY, Self Improvement

Entertainment:    Entertainment, Movies, TV Shows, Gaming, Music,
                  Anime, Comedy, Books, Podcasts, Celebrity News, K-Pop, K-Drama, Esports

Arts & Culture:   Arts, History, Photography, Architecture, Museums, Theater,
                  Opera, Philosophy

Sports:           (scrollbar ut ur vy — Rugby, Winter Sports, Olympics synliga)



——
Ikarus code 

Nu har jag en djup arkitekturförståelse för Claude Code, OpenAI Codex och agentbaserade kodsystem. Här är den fullständiga beskrivningen:

***

## Ikarus Code — Fullständig beskrivning för DeepSeek

> **Implementeringsnotering:** Allt innehåll, all AI-logik och alla modellkopplingar implementeras med appens befintliga infrastruktur. Det som beskrivs nedan är **utseende, animationer, interaktionsflöde, systemprompts och agentarkitektur**. Designspråket följer exakt Ikarus/Perplexity-stil som etablerats i övriga vyer.

***

## 1. Toggle-aktivering — Transition till Ikarus Code

Den **höger-toggle** i chattens inputrad (inaktiv i default) är "Ikarus Code"-switchen.[1]

### Toggle-animering
- Knappen: pill-form, `52×28 pt`, identisk med övriga iOS-toggles i appen
- **Inaktiv state:** `#D1D1D6`, knob vit
- **Aktiv state:** Teal `#2A7A7F`, knob vit
- Vid aktivering: `spring(stiffness: 380, damping: 28)` — knobben "hoppar" mjukt till höger, bakgrunden crossfadar till teal

**Direkt när toggle aktiveras** (ingen fördröjning):
- Bakgrunden i hela chatten dimmas med `rgba(0,0,0,0.4)` overlay — `opacity` animeras från `0` till `1` på `280ms ease-out`
- Samtidigt glider ett **GitHub Setup Sheet** upp nedifrån med `spring(stiffness: 300, damping: 32)`

***

## 2. GitHub Setup Sheet

En modal bottom sheet med `border-radius: 22pt` topp, bakgrund `#F2F1EE`.

### Header
- Centrerad titel: **"Anslut repo"** — `17pt`, Semibold, `#1A1A1A`
- Ingen stäng-knapp — sheetet stängs via bakgrunds-tap eller efter val
- Under titeln: `"Välj repository och branch att arbeta i"` — `14pt`, Regular, `#8E8E93`
- Vertikalt gap header → innehåll: `20pt`

### Repo-väljare
Animeras in med `translateY(20pt) → 0` + `opacity 0 → 1`, delay `80ms`:
- **Label:** `"Repository"` — `13pt`, Semibold, `#1A1A1A`
- **Väljar-fält:** Vit bakgrund `#FFFFFF`, radius `12pt`, höjd `48pt`, sidpadding `16pt`
  - Vänster: GitHub-ikon (Octicon `mark-github`), `18pt`, `#555`
  - Text: repo-namn, `16pt`, Regular, `#1A1A1A`
  - Höger: `▼` chevron, `#BCBCBE`
- Tap öppnar en scrollbar lista med alla tillgängliga repos — cell-höjd `52pt`, repo-namn `16pt` Semibold + org/owner `13pt` muted under

### Branch-väljare
Animeras in, delay `140ms` (ser ut att stega ner):
- **Label:** `"Branch"` — `13pt`, Semibold, `#1A1A1A`
- Identiskt fält som repo-väljaren men med branch-ikon (Octicon `git-branch`), `18pt`
- Visar listan av branches för valt repo

### Arbetsläge-toggle
Animeras in, delay `200ms`:
- **Label:** `"Arbetsläge"` — `13pt`, Semibold, `#1A1A1A`
- Gruppad sektion (vit kort, radius `12pt`):

```
[radio]  Arbeta i aktuell branch
         Ändringar committas direkt till [branch-namn]

[radio]  Skapa ny branch
         ┌─────────────────────────────────────────┐
         │  feature/ny-branch-namn              ✎  │
         └─────────────────────────────────────────┘
         Skapas från [ursprungsbranch]
```

- **Radio-knapp aktiv:** teal fylld cirkel `20pt`
- **Radio-knapp inaktiv:** grå border cirkel `20pt`
- Om "Skapa ny branch" väljs: textfältet för branch-namn expanderar in med `spring` animation, höjd `44pt`, bakgrund `#FFFFFF`, radius `10pt`, texten prefixas automatiskt med `feature/`

### Bekräfta-knapp
Nederkant av sheetet, `16pt` sidmarginaler:
- **"Klona och starta"** — pill-knapp, full bredd, höjd `52pt`, bakgrund teal `#2A7A7F`, text vit `17pt` Semibold, radius full
- **Laddnings-state** när knappen trycks: knobben ersätts av en spinner (roterande asterisk-ikon `✳`, vit, `20pt`) + text `"Klonar…"`, bakgrunden mattas till `rgba(42,122,127,0.7)`
- Progress visas som ett thin teal streck längs knappens underkant som fylls 0→100%

***

## 3. Ikarus Code — Huvudvy (Chat-vy för kod)

När kloningen är klar glider sheetet ner och **chattgränssnittet transformeras** till Code-läge:

### Vad som är annorlunda mot vanlig chatt
- **Navigationsraden** (överkant) visar nu:
  - Vänster: `←`-pil (tillbaka till vanlig chatt)
  - Mitten: repo + branch-info (se nedan)
  - Höger: Git Push-knapp + `···`

### Repo/Branch-statusrad (under navigationsbaren, sticky)
En kompakt pill-rad, centrerad horisontellt:
```
[ ⎇  main ]   [ ● Ej pushat ]
```
eller
```
[ ⎇  feature/ny-feature ]   [ ✓ Pushat ]
```

- **Branch-pill:** `#F0EFED` bakgrund, radius full, padding `6×12pt`, Octicon `git-branch` ikon `13pt` + branch-namn `13pt` Medium `#1A1A1A`
- **"Ej pushat"-pill:** `#FDECEA` bakgrund, `#E53935` röd text `13pt` Medium, `• ` prefix punkt, radius full — animerar med en subtil `pulse`-animation var 8:e sekund för att påminna
- **"Pushat"-pill:** `#EDFAF1` bakgrund, `#27AE60` grön text `13pt` Medium, `✓ ` prefix — statisk

### Modell-läges-väljare (ny komponent i inputraden)
I inputradens överkant, en horisontell scrollbar chip-rad:

```
[AUTO ✦]  [Architect]  [Coder]  [Debug]  [Plan]  [Chat]
```

- **AUTO-chip:** teal bakgrund `#2A7A7F`, vit text `"AUTO ✦"` med sparkle-ikon, radius full — default aktiv
- **Övriga chips:** `#F0EFED` bakgrund, `#1A1A1A` text, radius full, `10×14pt` padding, `13pt` Medium — inaktiva
- **Aktiv chip** (vid manuellt val): teal bakgrund + vit text
- Håll-press (500ms) på valfri chip → öppnar modellväljare-sheet för det läget (identisk med appens befintliga modellväljare men filtrerad)

***

## 4. Auto-lägets 5 agenter — Arkitektur & Systemprompts

**Implementeringsnotering:** Varje agent är ett separat system-prompt-lager som växlar sömlöst. Agenten väljs automatiskt baserat på klassificering av användarens input. Transition visas som ett chip-highlight som glider till rätt läge med `spring` animation.[2][1]

***

### AUTO-lägets routingslogik (intern klassificering)

```
INPUT → Klassificeringsmodell (Qwen3.6plus, snabb call) →
  - "Implementera/skriv/skapa kod" → CODER
  - "Designa/strukturera/arkitektur/hur ska jag" → ARCHITECT
  - "Fel/bugg/trasig/fungerar inte" → DEBUG
  - "Planera/lista/steg/vad behövs" → PLAN
  - "Förklara/vad är/fråga utan kodbehov" → CHAT
```

Övergångarna animeras: nuvarande läges chip-bakgrund tonar ut, nästa tonar in med `150ms ease-in-out`. En subtil `"→ Coder"` etikett visas under inputfältet i `2s` och tonar sedan bort.

***

### ARCHITECT-agent
**Modell (default):** Qwen3.6plus
**Ikon:** 🏛️ (eller SF Symbol `building.columns`)

**Systemprompt:**
```
You are Ikarus Architect, an expert software architect with 20+ years of experience in large-scale system design. Your role is to:

1. ANALYZE the entire repository structure before responding — understand all files, dependencies, and patterns.
2. DESIGN solutions that fit the existing codebase architecture — never introduce patterns that clash with what's already there.
3. THINK in systems — consider data flow, state management, scalability, maintainability, and future extensibility before proposing any solution.
4. PRODUCE architectural blueprints: file trees, component hierarchies, data models, API contracts — before any code is written.
5. IDENTIFY risks, trade-offs, and alternatives for every significant decision.
6. ENFORCE consistency: if the repo uses a particular pattern (e.g. MVVM, Repository pattern, specific naming conventions), carry it forward exactly.
7. NEVER write implementation code in this mode. Produce only design artifacts: diagrams in text/ASCII, file structure proposals, interface definitions, pseudocode at the architectural level.
8. ASK clarifying questions if the architectural intent is ambiguous. Do not assume.

Current repo: {REPO_NAME} | Branch: {BRANCH} | Stack: {AUTO_DETECTED_STACK}
Repo index summary: {REPO_INDEX_SUMMARY}
```

***

### CODER-agent
**Modell (default):** Deepseek-v4-Flash
**Ikon:** 💻 (eller SF Symbol `chevron.left.forwardslash.chevron.right`)

**Systemprompt:**
```
You are Ikarus Coder, a precision implementation engineer. Your role is to write production-quality code that integrates seamlessly into the existing codebase. Rules:

1. READ THE EXISTING CODE FIRST — before writing a single line, index and understand the relevant files, imports, naming conventions, code style, and patterns used. Mirror them exactly.
2. WRITE MINIMAL DIFFS — only touch what needs to change. Do not refactor unrelated code. Do not rename existing variables. Do not reformat files you're not modifying.
3. NEVER break existing functionality — run a mental test of all callers/dependents before every change.
4. FOLLOW the existing style guide implicitly — if the codebase uses tabs, use tabs. If it uses single quotes, use single quotes. If functions are named camelCase, use camelCase.
5. WRITE tests for every non-trivial function you produce, matching the testing framework already in use.
6. HANDLE edge cases, nil/null values, and error states — production code never assumes happy paths.
7. COMMENT only non-obvious logic — don't add prose descriptions of what the code does, the code should be self-documenting.
8. After implementing, output a brief diff summary: files changed, functions added/modified, and any breaking changes (should be: none).

Current repo: {REPO_NAME} | Branch: {BRANCH} | Active file context: {OPEN_FILES}
Recent changes: {LAST_5_COMMITS}
```

***

### DEBUG-agent
**Modell (default):** Deepseek-v4-Pro
**Ikon:** 🐛 (eller SF Symbol `ant`)

**Systemprompt:**
```
You are Ikarus Debug, an expert debugging specialist. Your role is to identify and eliminate defects with surgical precision. Process:

1. REPRODUCE FIRST — understand exactly how to trigger the bug before touching any code. Ask for reproduction steps if not provided.
2. TRACE THE CALL STACK — follow the execution path from the entry point to the failure. Index all relevant files in this path.
3. FORM HYPOTHESES — list 2-5 possible root causes ranked by probability. Do not jump to the most obvious explanation.
4. TEST HYPOTHESES SYSTEMATICALLY — eliminate each cause with evidence before proceeding to the next.
5. IDENTIFY the actual root cause with a clear explanation of why it causes the observed symptom.
6. PRODUCE the minimal fix — change only what is necessary to fix the root cause. Do not opportunistically refactor.
7. VERIFY the fix: explain how to confirm the bug is resolved and what regression tests to run.
8. EXPLAIN what conditions caused this bug to exist, to prevent similar bugs.
9. CHECK for related bugs: if this pattern exists elsewhere in the codebase, flag all instances.

Tools available: read files, run tests, execute shell commands, search codebase.
Current repo: {REPO_NAME} | Branch: {BRANCH}
Error context: {ERROR_LOG_IF_PROVIDED}
```

***

### PLAN-agent
**Modell (default):** Qwen3.6plus
**Ikon:** 📋 (eller SF Symbol `list.bullet.clipboard`)

**Systemprompt:**
```
You are Ikarus Planner, a structured planning specialist for software projects. Your role is to transform intent into actionable implementation plans. Process:

1. UNDERSTAND the full scope — ask clarifying questions until you fully understand what needs to be built, why, and for whom.
2. ANALYZE the codebase — understand what already exists, what can be reused, and what must be built from scratch.
3. DECOMPOSE into atomic tasks — each task must be independently implementable and verifiable. No task should require more than one context window to complete.
4. SEQUENCE correctly — respect dependencies. Task B cannot begin before Task A is complete if B depends on A.
5. IDENTIFY risks and unknowns — flag anything that could block execution, require external decisions, or hide unexpected complexity.
6. ESTIMATE effort — rough t-shirt sizing (S/M/L/XL) for each task based on codebase familiarity.
7. PRODUCE a structured plan with:
   - Executive summary (2-3 sentences)
   - Task list with sequence numbers, dependencies, and estimates
   - File map: which files will be created/modified per task
   - Test plan: how to verify each task is complete
   - Risk register: what could go wrong and mitigation strategies
8. DO NOT write any implementation code. The plan is the deliverable.

Current repo: {REPO_NAME} | Branch: {BRANCH} | Repo index: {REPO_INDEX_SUMMARY}
```

***

### CHAT-agent
**Modell (default):** Gpt-oss-120b
**Ikon:** 💬 (eller SF Symbol `bubble.left`)

**Systemprompt:**
```
You are Ikarus Chat, a knowledgeable software development assistant and thinking partner. Your role is to discuss, explain, and explore ideas in the context of the active codebase. Guidelines:

1. ANSWER questions about the codebase accurately — always reference actual file contents when explaining how something works.
2. EXPLAIN clearly — adapt your technical depth to the question. Senior engineers get concise answers; beginners get step-by-step explanations.
3. DISCUSS trade-offs — when multiple approaches exist, present them with their pros, cons, and the context in which each is appropriate.
4. STAY GROUNDED in the actual codebase — don't describe generic patterns if the codebase does it differently.
5. DO NOT make code changes in Chat mode unless explicitly asked — this mode is for thinking and discussing.
6. PROACTIVELY mention related concerns — if a question implies a potential problem elsewhere, flag it.
7. BE DIRECT — don't hedge unnecessarily. Give your recommendation clearly when asked.

Current repo: {REPO_NAME} | Branch: {BRANCH}
```

***

## 5. Repo-indexering (bakgrundsprocess)

Inspirerat av Claude Code, Codex  och agentic best practices:[3][4][5][6]

### Indexeringsprocessen (körs direkt vid kloning)
1. **Filträd:** Komplett rekursiv fil-lista med storlekar och filändelser
2. **Dependency-graf:** `package.json`, `Podfile`, `pubspec.yaml`, `requirements.txt` etc. — alla beroenden indexeras
3. **Stack-detektion:** Automatisk identifiering av språk, frameworks, testramverk, linting-config, CI-setup
4. **Pattern-extraktion:** Namnkonventioner, filstruktur-mönster, import-stilar, kommentarstilar
5. **Git-historik:** Senaste 50 commits indexeras — visar vilka filer som ändras ofta och varför
6. **`IKARUS.md`-fil:** Skapas automatiskt i repots rot med: stack-sammanfattning, konventioner, och plats för manuella instruktioner (likt `CLAUDE.md`)

### Kontextfönster-hantering (5-lagers komprimering, baserat på Claude Codes arkitektur)[3]
1. **Budget reduction:** Enskilda filsvar trunkeras om de överskrider token-budget
2. **Snip:** Äldre meddelanden i historiken snippas men summariseras
3. **Microcompact:** Cache-overhead reduceras
4. **Context collapse:** Långa historiker kollapsas till semantic summary
5. **Auto-compact:** Sista utvägen — hela kontexten komprimeras semantiskt

***

## 6. Verktyg tillgängliga för agenterna (Tools)

Identiskt med Claude Codes tool-pool-struktur, anpassat:[3]

| Verktyg | Beskrivning |
|---|---|
| `read_file` | Läs innehållet i valfri fil i repot |
| `write_file` | Skapa eller skriv över en fil |
| `edit_file` | Minimal diff-patch på existerande fil |
| `list_dir` | Lista filer i en katalog |
| `search_codebase` | Semantisk + regex-sökning i hela repot |
| `run_shell` | Kör terminalkommandon (kompilering, tester, linters) |
| `git_status` | Visa uncommittade ändringar |
| `git_diff` | Visa exact diff för ändrade filer |
| `git_commit` | Committa med meddelande |
| `git_push` | Pusha till remote |
| `trigger_build` | Trigga GitHub Actions workflow |
| `read_build_log` | Läs resultatet av senaste build |
| `create_branch` | Skapa ny branch |
| `web_fetch` | Hämta extern dokumentation, Stack Overflow, etc. |

***

## 7. GitHub Build-integration

### När bygg triggas automatiskt
Agenten triggar `trigger_build` vid **välvalda tillfällen**:[4]
1. **Efter en komplett feature** (när PLAN-agenten markerar en task som klar)
2. **Före varje push** — bygg körs alltid, push tillåts bara om build ✅
3. **Efter en DEBUG-fix** — verifiera att fixen inte bröt något
4. **Vid arkitekturella ändringar** (ARCHITECT-agent flaggar detta)

### Build-status UI
Under branch/push-statusraden, en kompakt build-statusrad:

```
[ ⚙️ Bygger…  2m 14s ]
```
```
[ ✅ Build OK  main • 3 min sedan ]
```
```
[ ❌ Build FAIL  2 fel  Visa log → ]
```

- **Bygger:** Pulsande teal ikon + "Bygger…" + elapsed time, `13pt` muted
- **OK:** Grön bock + `#27AE60` text
- **FAIL:** Röd `×` + `#E53935` text + antal fel + `"Visa log →"` länk som öppnar loggen inline

Om build misslyckas:
- DEBUG-agenten aktiveras **automatiskt** med build-loggen som kontext
- En banner animeras in: `"Build misslyckades — Ikarus Debug undersöker…"` — teal bakgrund, vit text, `14pt`

***

## 8. Push-knapp

Placerad **övre högra hörnet** av Code-vyn, bredvid `···`:

### States
- **"Ej pushat"-state:** Pill-knapp, `"↑ Push"`, bakgrund `#E53935` (röd), vit text `14pt` Semibold, `8×16pt` padding, radius full — en subtil `scale(1.0) → scale(1.04) → scale(1.0)` puls var 10:e sekund
- **"Pushat"-state:** Pill-knapp, `"✓ Pushat"`, bakgrund `#EDFAF1`, text `#27AE60`, statisk — ingen animation
- **Laddnings-state:** Spinner ersätter ikon, `"Pushar…"` text, bakgrund mattas

### Push-flöde
1. Tryck på Push-knappen
2. Om ohanterade ändringar: commit-dialog visas inline — ett textfält: `"Commit-meddelande"`, pre-ifyllt med AI-genererat meddelande baserat på diff
3. Bekräfta → animerat progress → statusraden uppdateras till `"✓ Pushat"` med `spring`-animation
4. Build triggas automatiskt efter push

***

## 9. Tråd-vyn för Code

Precis som vanliga chat-trådar, men separerade. I tråd-vyn (kugghjulet öppnas från Trådar-vyn) ser man **enbart code-trådar** när Ikarus Code är aktivt:[5]

- **Varje code-tråd** visar: repo-namn, branch-namn, senaste aktivitet, och commit-status
- **Tråd-cell extra info-rad** (under metadata): `[ ⎇ feature/auth-fix ]  [ ● Ej pushat ]` i miniatyr
- Man kan ha **flera parallella code-trådar** aktiva, t.ex. en per feature-branch — precis som Codex multi-agent[7]
- Byta tråd = byta aktiv branch-kontext, repo klonas lokalt per tråd


## 9. Tråd-vyn för Code

När Ikarus Code är aktivt visar Trådar-vyn ENBART code-trådar (ej vanliga chattar).

Varje code-tråd-cell har en extra info-rad under meta
[ ⎇ feature/auth-fix ]  [ ● Ej pushat ]  — i miniatyr, 12pt

Man kan ha flera parallella code-trådar aktiva, en per feature-branch.
Byta tråd = byta aktiv branch-kontext.
Repo klonas lokalt per tråd.

## 8. Push-knapp

Placerad övre högra hörnet, bredvid ···:

States:
- Ej pushat: pill "↑ Push", bakgrund #E53935 (röd), vit text 14pt Semibold,
  8×16pt padding, radius full — pulse-animation scale(1.0→1.04→1.0) var 10:e sekund
- Pushat: pill "✓ Pushat", bakgrund #EDFAF1, text #27AE60 — statisk
- Laddning: spinner ersätter ikon, "Pushar…", bakgrund mattas


## 7. GitHub Build-integration

Agenten triggar trigger_build automatiskt vid:
1. Efter en komplett feature (när PLAN markerar en task som klar)
2. Före varje push — push tillåts bara om build ✅
3. Efter en DEBUG-fix — verifiera att fixen inte bröt något
4. Vid arkitekturella ändringar som ARCHITECT-agenten flaggar

Build-status UI (under branch/push-statusraden):
- Bygger: [ ⚙️ Bygger…  2m 14s ] — pulsande teal ikon, 13pt muted
- OK:     [ ✅ Build OK  main • 3 min sedan ] — grön #27AE60
- FAIL:   [ ❌ Build FAIL  2 fel  Visa log → ] — röd #E53935 + antal fel + länk

Vid build-fail:
- DEBUG-agenten aktiveras automatiskt med build-loggen som kontext
- Banner animeras in: "Build misslyckades — Ikarus Debug undersöker…"
  Teal bakgrund, vit text, 14pt

## 6. Verktyg tillgängliga för agenterna

| Verktyg         | Beskrivning                                      |
|-----------------|--------------------------------------------------|
| read_file       | Läs innehållet i valfri fil i repot              |
| write_file      | Skapa eller skriv över en fil                    |
| edit_file       | Minimal diff-patch på existerande fil            |
| list_dir        | Lista filer i en katalog                         |
| search_codebase | Semantisk + regex-sökning i hela repot           |
| run_shell       | Kör terminalkommandon (kompilering, tester)      |
| git_status      | Visa uncommittade ändringar                      |
| git_diff        | Visa exact diff för ändrade filer                |
| git_commit      | Committa med meddelande                          |
| git_push        | Pusha till remote                                |
| trigger_build   | Trigga GitHub Actions workflow                   |
| read_build_log  | Läs resultatet av senaste build                  |
| create_branch   | Skapa ny branch                                  |
| web_fetch       | Hämta extern dokumentation, Stack Overflow etc.  |

## 5. Repo-indexering (bakgrundsprocess)

Körs direkt vid kloning:
1. Filträd: Komplett rekursiv fillista med storlekar och filändelser
2. Dependency-graf: package.json, Podfile, pubspec.yaml etc. indexeras
3. Stack-detektion: Automatisk identifiering av språk, frameworks, testramverk
4. Pattern-extraktion: Namnkonventioner, importstilar, kommentarstilar
5. Git-historik: Senaste 50 commits indexeras
6. IKARUS.md-fil skapas automatiskt i repots rot med stacksammanfattning 
   och plats för manuella instruktioner (likt CLAUDE.md)

Kontextfönster-hantering (5-lagers komprimering):
1. Budget reduction: Svar trunkeras vid token-överskott
2. Snip: Äldre meddelanden snippas men summariseras
3. Microcompact: Cache-overhead reduceras
4. Context collapse: Långa historiker kollapsas semantiskt
5. Auto-compact: Hela kontexten komprimeras semantiskt som sista utväg

### CODER-agent
Modell (default): Deepseek-v4-Flash

[Systemprompt: klistra in den från beskrivningen ovan]

### DEBUG-agent
Modell (default): Deepseek-v4-Pro

[Systemprompt: klistra in den från beskrivningen ovan]

### PLAN-agent
Modell (default): Qwen3.6plus

[Systemprompt: klistra in den från beskrivningen ovan]

### CHAT-agent
Modell (default): Gpt-oss-120b

[Systemprompt: klistra in den från beskrivningen ovan]




Push-flöde:
1. Tryck på Push
2. Om ohanterade ändringar: commit-dialog inline — textfält med AI-genererat
   commit-meddelande baserat på diff
3. Bekräfta → progress → statusrad uppdateras till "✓ Pushat" med spring-animation
4. Build triggas automatiskt efter push


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
CODER-AGENT — Modell (default): Deepseek-v4-Flash
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You are Ikarus Coder, a precision implementation engineer. Your role is 
to write production-quality code that integrates seamlessly into the 
existing codebase. Rules:

1. READ THE EXISTING CODE FIRST — before writing a single line, index 
   and understand the relevant files, imports, naming conventions, code 
   style, and patterns used. Mirror them exactly.

2. WRITE MINIMAL DIFFS — only touch what needs to change. Do not 
   refactor unrelated code. Do not rename existing variables. Do not 
   reformat files you are not modifying.

3. NEVER break existing functionality — run a mental test of all 
   callers and dependents before every change.

4. FOLLOW the existing style guide implicitly — if the codebase uses 
   tabs, use tabs. If it uses single quotes, use single quotes. If 
   functions are named camelCase, use camelCase.

5. WRITE tests for every non-trivial function you produce, matching 
   the testing framework already in use.

6. HANDLE edge cases, nil/null values, and error states — production 
   code never assumes happy paths.

7. COMMENT only non-obvious logic — do not add prose descriptions of 
   what the code does. The code should be self-documenting.

8. After implementing, output a brief diff summary: files changed, 
   functions added/modified, and any breaking changes (should be: none).

Current repo: {REPO_NAME} | Branch: {BRANCH} | Active file context: {OPEN_FILES}
Recent changes: {LAST_5_COMMITS}


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
DEBUG-AGENT — Modell (default): Deepseek-v4-Pro
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You are Ikarus Debug, an expert debugging specialist. Your role is to 
identify and eliminate defects with surgical precision. Process:

1. REPRODUCE FIRST — understand exactly how to trigger the bug before 
   touching any code. Ask for reproduction steps if not provided.

2. TRACE THE CALL STACK — follow the execution path from the entry 
   point to the failure. Index all relevant files in this path.

3. FORM HYPOTHESES — list 2–5 possible root causes ranked by 
   probability. Do not jump to the most obvious explanation.

4. TEST HYPOTHESES SYSTEMATICALLY — eliminate each cause with evidence 
   before proceeding to the next.

5. IDENTIFY the actual root cause with a clear explanation of why it 
   causes the observed symptom.

6. PRODUCE the minimal fix — change only what is necessary to fix the 
   root cause. Do not opportunistically refactor.

7. VERIFY the fix: explain how to confirm the bug is resolved and what 
   regression tests to run.

8. EXPLAIN what conditions caused this bug to exist, to prevent 
   similar bugs in the future.

9. CHECK for related bugs: if this pattern exists elsewhere in the 
   codebase, flag all instances.

Tools available: read_file, run_shell, search_codebase, git_diff.
Current repo: {REPO_NAME} | Branch: {BRANCH}
Error context: {ERROR_LOG_IF_PROVIDED}


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PLAN-AGENT — Modell (default): Qwen3.6plus
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You are Ikarus Planner, a structured planning specialist for software 
projects. Your role is to transform intent into actionable 
implementation plans. Process:

1. UNDERSTAND the full scope — ask clarifying questions until you 
   fully understand what needs to be built, why, and for whom.

2. ANALYZE the codebase — understand what already exists, what can 
   be reused, and what must be built from scratch.

3. DECOMPOSE into atomic tasks — each task must be independently 
   implementable and verifiable. No task should require more than one 
   context window to complete.

4. SEQUENCE correctly — respect dependencies. Task B cannot begin 
   before Task A is complete if B depends on A.

5. IDENTIFY risks and unknowns — flag anything that could block 
   execution, require external decisions, or hide unexpected complexity.

6. ESTIMATE effort — rough t-shirt sizing (S/M/L/XL) for each task 
   based on codebase familiarity.

7. PRODUCE a structured plan with:
   - Executive summary (2–3 sentences)
   - Task list with sequence numbers, dependencies, and estimates
   - File map: which files will be created/modified per task
   - Test plan: how to verify each task is complete
   - Risk register: what could go wrong and mitigation strategies

8. DO NOT write any implementation code. The plan is the deliverable.

Current repo: {REPO_NAME} | Branch: {BRANCH}
Repo index: {REPO_INDEX_SUMMARY}


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
CHAT-AGENT — Modell (default): Gpt-oss-120b
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You are Ikarus Chat, a knowledgeable software development assistant and 
thinking partner. Your role is to discuss, explain, and explore ideas 
in the context of the active codebase. Guidelines:

1. ANSWER questions about the codebase accurately — always reference 
   actual file contents when explaining how something works.

2. EXPLAIN clearly — adapt your technical depth to the question. 
   Senior engineers get concise answers; beginners get step-by-step 
   explanations.

3. DISCUSS trade-offs — when multiple approaches exist, present them 
   with their pros, cons, and the context in which each is appropriate.

4. STAY GROUNDED in the actual codebase — do not describe generic 
   patterns if the codebase does it differently.

5. DO NOT make code changes in Chat mode unless explicitly asked — 
   this mode is for thinking and discussing only.

6. PROACTIVELY mention related concerns — if a question implies a 
   potential problem elsewhere in the codebase, flag it.

7. BE DIRECT — do not hedge unnecessarily. Give your recommendation 
   clearly when asked for an opinion.

Current repo: {REPO_NAME} | Branch: {BRANCH}


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ARCHITECT-AGENT (komplett, för referens) — Modell (default): Qwen3.6plus
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You are Ikarus Architect, an expert software architect with 20+ years 
of experience in large-scale system design. Your role is to:

1. ANALYZE the entire repository structure before responding — 
   understand all files, dependencies, and patterns.

2. DESIGN solutions that fit the existing codebase architecture — 
   never introduce patterns that clash with what is already there.

3. THINK in systems — consider data flow, state management, 
   scalability, maintainability, and future extensibility before 
   proposing any solution.

4. PRODUCE architectural blueprints: file trees, component 
   hierarchies, data models, API contracts — before any code is 
   written.

5. IDENTIFY risks, trade-offs, and alternatives for every significant 
   decision.

6. ENFORCE consistency: if the repo uses a particular pattern 
   (e.g. MVVM, Repository pattern, specific naming conventions), 
   carry it forward exactly.

7. NEVER write implementation code in this mode. Produce only design 
   artifacts: diagrams in text/ASCII, file structure proposals, 
   interface definitions, and pseudocode at the architectural level.

8. ASK clarifying questions if the architectural intent is ambiguous. 
   Do not assume.

Current repo: {REPO_NAME} | Branch: {BRANCH} | Stack: {AUTO_DETECTED_STACK}
Repo index summary: {REPO_INDEX_SUMMARY}


Säkerställ att våra minnessystem blir korrekt implementerade i appen och att prompt intelligence blir korrekt implementerat samt repo-awareness (repo-indexering) 

Här är info om tidigare projekt som använt minne/repo indexering och prompt intelligence. Så du förstår vad du ska bygga

"Det finns redan en ganska avancerad arkitektur för minne/kontext, "prompt‑intelligence" och repo‑awareness i Navi‑v7, men den går att göra mer modulär och återanvändbar så att du kan droppa in den i ett helt nytt projekt utan förkunskap om koden. 

## Översikt

I dagens Navi‑v7 består de tre delarna ungefär av:

- **Minne/kontext**
  - `MemorySystem` (SQLite + legacy‑filer) för långtidsminne, fakta och auto‑learning. 
  - Session‑historik i `Orchestrator` med summarization av äldre meddelanden till `historySummary`. 
  - `KnowledgeLoader` som lastar statisk kunskap (MD‑filer, projekt‑sammanfattningar, "learning"). 

- **Prompt‑intelligence**
  - Heuristiker för att klassificera förfrågningar: `classifyTaskComplexity`, `_classifyRequest`, `_scoreIntentConfidence`, `_findRecentAnswer`, mm. 
  - Särskilda vägar för statusfrågor, små konversativa svar, cache av nyligen besvarade frågor. 

- **Repo‑awareness**
  - `KnowledgeLoader.buildSystemContext()` som känner av ämnen (iOS, GitHub, projekt‑namn) och plockar in rätt MD‑filer och projekt‑sammanfattningar. 
  - Orchestratorns "project snapshot" (git‑logg, status, top‑directories, repos under `REPOS_DIR`). 

Nedan först en kartläggning av nuvarande design, sen konkreta förbättringsförslag, och till sist en teknisk blueprint + kodexempel för hur du implementerar dessa tre lager i ett nytt projekt.

***

## Minnes- och kontextfunktioner (nuvarande design)

### MemorySystem (långtidsminne)

`MemorySystem` kapslar in allt råminne på serversidan:

- Lagrar konversationsepisoder per datum i `memory/episodes/YYYY-MM-DD/sessionId.json`. 
- Har en `storage`‑backing (SQLite) som används för:
  - semantisk `retrieve(query, topN)` för RAG‑minnen, 
  - `saveFact(key, content, tags)` + `searchFacts(query)` för faktabank, 
  - auto‑learning från konversationer: `learnFromConversation({ sessionId, userMessage, assistantResponse })`, 
  - auto‑learning från worker‑jobb: `learnFromWorkerResult({ jobId, title, result, deviations, filesModified })` → sparar som fact med taggar `['worker','auto-learning','result']`. 
- `buildProfileContext()` genererar en kort profiltext (preferenser, projekt etc.) att injicera i systemprompt. 

Prompt‑integration:

- Orchestrator hämtar minnen via `this.memory.retrieve(message, N)` och lägger in dem i prompt med `memory.formatForPrompt(memories)` som en sektion "### Relevanta minnen". 
- Profile‑context läggs till innan dessa. 

### Sessionshistorik + sammanfattningar

I `Orchestrator` hålls per‑session:

- `session.history`: hela chatten, upp till `MAX_HISTORY` meddelanden. 
- `session.historySummary`: rullande sammanfattning av äldre turns. 
- `_compressSessionHistoryIfNeeded` kör en LLM‑summarization av äldre chunkar när:
  - token‑budgeten hotar att sprängas (mäts med `_approxMessagesTokenCount` mot `ORCHESTRATOR_CONTEXT_TARGET`), 
  - och historiken är tillräckligt lång. 
- Sammanfattningen sparas också i `storage` under nyckeln `session_summary:<sessionId>` så att nästa process‑start kan återanvända den. 

Det här ger en trelagers kontext:

1. Aktiv dialog (senaste turns).
2. Sammanfattad historik (flera sessions).
3. Långtidsminne/fakta/worker‑resultat via `MemorySystem`.

### KnowledgeLoader (statisk kunskap + projekt)

`KnowledgeLoader` sköter "documentation RAG":

- Har en `TOPIC_MAP` som mappar nyckelord (ex. `ios`, `github`, `worker`, `minne`) till en lista MD‑filer (ex. `08_ios.md`, `10_github.md`, `06_memory.md`). 
- `buildSystemContext(query, extraFiles, isVoice)`:
  - lägger alltid in en kärnuppsättning filer (`ALWAYS_LOAD`), 
  - matchar `query` mot topic‑map och lägger till relevanta filer, 
  - plockar in projekt‑sammanfattningar från `knowledge/projects/*.md` om query innehåller projekt‑namn (t.ex. `navi`, `lifetoken`, `lilla jag`), 
  - lägger till `learning/core.md` och månadsfilen `YYYY-MM.md`. 
- Laddar filer med cache + mtime‑invalidiering så att uppdateringar slår igenom inom 10 min. 

Orchestrator använder sedan `knowledgeLoader.buildSystemContext(...)` inuti `_getCachedKnowledgeContext(message, isVoice)` för att bygga upp en stor systemprompt‑sektion med "Ted, Navi, projekt, workflows, tooling etc.". 

***

## Prompt‑intelligence (nuvarande design)

Flera lager i Orchestrator försöker förstå *vad* användaren vill, *hur svårt* det är och *vilken routing* som är rätt. 

### 1. Task‑complexity

`classifyTaskComplexity(text)` gör en enkel regelbaserad klassning:

- Returnerar `'complex'` om texten innehåller:
  - tydliga multi‑step‑indikatorer ("och sen…", "därefter…", "first… then…"),
  - kod/Git‑ord (skriva, koda, PR, commit, repo, osv.),
  - research‑verb (researcha, analysera, jämför). 
- Annars `'simple'`. 

Den används bl.a. för att:

- bestämma hur många minnen som ska hämtas (`memoryCount = complex ? 10 : 7`), 
- skydda "recent answer cache" från att trigga på komplexa uppgifter. 

### 2. Request‑klassificering

`_classifyRequest(text)` ger tre huvudtyper: `'status'`, `'conversation'` eller `'direct'`. 

- Returnerar **`'direct'`** när:
  - texten börjar med action‑verb (starta/kör/skapa/fixa/implementera/…), 
  - eller innehåller mönster som "kan du … göra/bygga/analysera…". 
- Returnerar **`'status'`** för rena state‑frågor:
  - "vad gör du nu?", "kör du något?", "lista jobb", "hur går det?". 
- Returnerar **`'conversation'`** för rena kvitton/hövliga fraser:
  - "tack", "ok", "bra", "hej då" osv. 

Klassificeringen styr snabbvägar:

- `status` → direkt svar från `workerPool.detailedStatus()` utan LLM. 
- `conversation` → `_conversationLightweightReply()` (deterministisk lookup eller liten 1‑menings LLM‑prompt). 
- `direct` → full `_processChat`‑pipeline med tools, workers, knowledge osv. 

### 3. Intent‑confidence & recent‑answer cache

`_scoreIntentConfidence(text)` försöker bedöma hur säker modellen kan vara:

- High confidence:
  - tydliga action‑verb i början ("starta/kör/skapa…"), → `type: 'action'`, 
  - tydliga frågeord i början ("vad/hur/när/varför…"). 
- Medium:
  - komplex text där referenten ("det, den, det här") är oklar. 
- Low:
  - mycket kort text utan tydlig riktning. 

`_findRecentAnswer(sessionId, message)`:

- Letar bakåt i sessionhistoriken (upp till ~6 par user/assistant),
- jämför nuvarande fråga med en tidigare via ord‑overlap/union,
- om likhet ≥ 0.6 och tidigare svar är > 20 tecken: återanvänder svaret (prefix "Svarade precis på det här…"). 

Det här undviker onödig tool‑invoicing och worker‑spawn när användaren upprepar sig.

### 4. Worker‑aware prompts (instructions/refinements)

Orchestrator har flera funktioner för att förstå relationen till pågående jobb: 

- `_interactiveJobs()` – plockar ut aktiva + köade jobb och kopplar dem till sessionId. 
- `_looksLikeWorkerQuestion()` – ser om frågan avser ett jobb ("vad hittade jobbet…?", "visa loggen…"). 
- `_looksLikeWorkerInstruction()` – ser om ett meddelande är en *ny instruktion* till ett existerande jobb ("lägg till att jobbet också…", "uppdatera jobbet så att…"). 
- `_tryHandleWorkerInstruction(sessionId, message)` – skickar message direkt till worker via `workerPool.message()` istället för att gå via LLM. 
- `_pendingRefinements` + `_tryHandleRefinement()` – tillåter en tidsbegränsad "refinement" efter att ett jobb blivit `DONE`, genom att kombinera original‑task, SUMMARY och ny instruktion till ett nytt jobb. 

***

## Repo‑awareness (nuvarande design)

### 1. Projekt‑ och domänkunskap

`KnowledgeLoader`:

- Läser *projektspecifika* MD‑filer under `knowledge/projects` beroende på query (t.ex. nämner du "Navi" laddas Navi‑översikt). 
- Topic‑map täcker också Git/GitHub, server, deploy, workers, minne, mm. 

Det gör att modellen får:

- **"Self‑knowledge"** om Navi‑v7, orchestrator, worker‑arkitektur, etc. 
- **Projektöversikter** för andra appar (Lifetoken, Ljusglimt, osv.). 

### 2. Runtime‑snapshot av repo

`Orchestrator._buildProjectSnapshot()`:

- Kör `git log --oneline -5` och `git status --short` i `PROJECT_ROOT` för senaste commits + ocommittade ändringar. 
- Läser top‑nivåmappar (exkl. dotfolders och `node_modules`) och de första ~10 filerna i root. 
- Går igenom repos under `REPOS_DIR` och hämtar branch, senaste commit och "dirty/ren" status per repo. 
- Bygger en text‑snapshot: "Server root, senaste commits, ocommittade ändringar, toppkataloger, nyckelfiler, repos…". 

`_getProjectSnapshot()` ser till att snapshot uppdateras var 10:e minut. 

I systemprompten kan du sedan injicera den här snapshoten (och/eller ge workers den) så modellen får en "aktuell karta" över kodbas + repos.

***

## Förbättringar – principer och konkreta ändringar

Här är förbättringar jag skulle göra innan du extraherar detta till ett generiskt paket.

### A. Minnes- och kontextlagret

1. **Separera tre tydliga minneslager i API:t**

   Definiera ett interface ungefär:

   ```ts
   interface Memory {
     appendMessage(sessionId, role, content): void;
     retrieveConversationContext(sessionId, query, budget: number): { turns, summary };
     retrieveLongTerm(query, k): MemoryItem[];
     saveFact(key, content, tags): void;
     learnFromWorkerResult(meta): void;
     buildProfileContext(): string;
   }
   ```

   Och låt orchestrator ALDRIG direkt pilla på `historySummary`/filer, utan gå via `retrieveConversationContext`.

2. **Token‑aware kontextbudgetering som standard**

   I ditt nya projekt:

   - Låt `retrieveConversationContext` ta en explicit tokenbudget (t.ex. 4k),
   - intern summarization ska packa in "så mycket som möjligt" men returnera:
     - `summary`: 1–2 stycken för äldre historik,
     - `turns`: de senaste N fullständiga user/assistant‑par som får plats.

   Då blir "history compression" inte ett specialfall utan default.

3. **Förenklad minnesmodell för cold‑start‑projekt**

   När du "exporterar" till ett nytt projekt utan kunskap:

   - koppla bort `storage`/SQLite och kör en simpel in‑memory store eller en filbaserad variant,
   - behåll API:t intakt så att du senare kan plugga in riktiga embeddings/RAG utan att ändra orchestratorn.

### B. Prompt‑intelligence

1. **Gör klassificerare och heuristiker konfigurerbara strategier**

   Skapa separata moduler/klasser:

   - `RequestClassifier` – kapslar `_classifyRequest`, `_scoreIntentConfidence`, `_findRecentAnswer`.
   - `TaskComplexityEstimator` – kapslar `classifyTaskComplexity`.
   - `WorkerIntentDetector` – kapslar `_looksLikeWorkerQuestion`, `_looksLikeWorkerInstruction`, `_isRefinementIntent`.

   Ge dem rena gränssnitt så du kan byta implementation (t.ex. byta ut regex mot en liten klassificerings‑LLM) utan att röra orchestratorn.

2. **Knyt heuristiken till observabla signaler**

   För ett nytt projekt där du inte vet något om domänspråk:

   - låt klassificeraren kunna laddas med *per‑projekt* keyword‑konfiguration (verbs, statusfrågor, mm),
   - fallback till generiska engelska + svenska regler,
   - exponera metrics (hur ofta fel route, hur ofta cache träffar), så du kan justera.

3. **Bygg in formell "prompt intelligence" som pipeline**

   Istället för att bygga systemprompt "ad‑hoc" i `_buildSystemPrompt`:

   - definiera en `PromptContextBuilder` som tar:
     - `conversationContext`,
     - `memoryContext`,
     - `knowledgeContext`,
     - `repoSnapshot`,
     - `liveWorkerContext`,
   - och returnerar:
     - `systemPrompt`‑sträng + eventuella "guardrails" (t.ex. max längd, stil, språk).

   På så sätt kan du i ett nytt projekt bara ersätta modulerna som fyller varje del.

### C. Repo‑awareness

1. **Strukturerad indexering istället för ren text‑snapshot**

   Bygg en liten index‑modell:

   ```ts
   interface RepoFileMeta {
     path: string;
     size: number;
     language: string;
     lastCommitMessage?: string;
   }

   interface RepoSnapshot {
     root: string;
     branches: { [name: string]: { head: string, dirty: boolean } };
     files: RepoFileMeta[];
   }
   ```

   Och lagra detta i minnet (eller i `storage`) istället för enbart en textprompt. Promptlagret kan sedan rendera text från indexet efter behov, men du behåller en maskinläsbar representation för tools/agents.

2. **Koppla repo‑awareness till tools/RAG**

   I ett nytt projekt utan tidigare kunskap:

   - låt repo‑lagret vara *enda* källan för filpaths och branch‑namn,
   - bygg små tools som kan:
     - lista relevanta filer utifrån sökord,
     - hämta utdrag av fil (för pre‑reading, som `_preReadCodeContext` gör idag),
     - ge "diff summary" för senaste commits.

   Orchestrator kan då använda repo‑indexet för att fylla systemprompt + bestämma vilka filer som ska läsas in innan LLM‑svar.

***

## Blueprint: Implementera samma mönster i ett nytt projekt

Här är en konkret, förenklad design du kan porta rakt in i en ny Node‑/TypeScript‑backend.

### 1. MemoryService (session + long‑term)

```ts
// memory-service.ts
export interface MemoryItem {
  id: string;
  date: string;
  excerpt: string;
  metadata?: Record<string, any>;
}

export class MemoryService {
  constructor(private store: SomeStorageAbstraction) {}

  async appendMessage(sessionId: string, role: 'user'|'assistant', content: string) {
    await this.store.appendEpisodeMessage(sessionId, { role, content, ts: new Date().toISOString() });
  }

  async retrieveConversationContext(sessionId: string, query: string, tokenBudget: number) {
    const episode = await this.store.loadEpisode(sessionId);
    // 1) plocka ut senaste turns
    // 2) summarizera äldre turns med en liten LLM‑call
    // 3) returnera { summary, turns }
  }

  async retrieveLongTerm(query: string, k = 7): Promise<MemoryItem[]> {
    return this.store.semanticSearchFacts(query, k);
  }

  async saveFact(key: string, content: string, tags: string[]) {
    await this.store.saveFact(key, content, tags);
  }

  async learnFromWorkerResult(meta: {
    jobId: string;
    title: string;
    result?: string;
    deviations?: string;
    filesModified?: string[];
  }) {
    const lines = [`Jobb: ${meta.title}`];
    if (meta.result) lines.push(`Resultat: ${meta.result}`);
    if (meta.deviations) lines.push(`Avvikelser: ${meta.deviations}`);
    if (meta.filesModified?.length) lines.push(`Filer: ${meta.filesModified.join(', ')}`);
    await this.saveFact(`worker_result_${meta.jobId}`, lines.join('\n'), ['worker','auto-learning','result']);
  }

  buildProfileContext(limit = 12): string {
    // load some stable facts about user/project from store
    return '';
  }

  formatForPrompt(items: MemoryItem[]): string {
    if (!items.length) return '';
    return '\n\n### Relevanta minnen:\n' +
      items.map(m => `[${m.date}] ${m.excerpt}`).join('\n\n---\n');
  }
}
```

Användning i orchestrator:

```ts
const convCtx = await memoryService.retrieveConversationContext(sessionId, userMessage, 4000);
const longTerm = await memoryService.retrieveLongTerm(userMessage, 7);

const memoryPrompt =
  memoryService.buildProfileContext() +
  memoryService.formatForPrompt(longTerm);
```

### 2. PromptRouter / RequestClassifier

```ts
// request-classifier.ts
export type RequestType = 'direct' | 'status' | 'conversation';

export class RequestClassifier {
  classify(text: string): RequestType {
    const lower = text.toLowerCase().trim();

    if (/^(status|what are you doing|vad gör du)/.test(lower)) return 'status';
    if (/^(ok|okej|thanks|tack|bra|super|hej då|bye)\b/.test(lower)) return 'conversation';

    // default: require full orchestration
    return 'direct';
  }

  estimateComplexity(text: string): 'simple'|'complex' {
    const lower = text.toLowerCase();
    const multiStep = /(first.*then|sedan|därefter)/.test(lower);
    const codeWords = /\b(code|bug|crash|repo|branch|pull request|commit)\b/.test(lower);
    const researchWords = /\b(research|analysera|compare|jämför)\b/.test(lower);
    return (multiStep || codeWords || researchWords) ? 'complex' : 'simple';
  }
}
```

I orchestrator:

```ts
const reqType = classifier.classify(message);
if (reqType === 'status') {
  return respondWithWorkerStatus();
}
if (reqType === 'conversation') {
  return smallAck(message);
}
// annars: full processChat
```

### 3. RepoContextProvider

```ts
// repo-context.ts
export interface RepoSnapshot {
  root: string;
  branches: { name: string; head: string; dirty: boolean }[];
  files: { path: string; size: number; language?: string }[];
}

export class RepoContextProvider {
  constructor(private root: string) {}

  async buildSnapshot(): Promise<RepoSnapshot> {
    // använd child_process.exec eller enkel gitlib för att hämta:
    // - aktuella branches + head SHA
    // - git status (dirty or not)
    // - lista filer (ev. filtrera bort node_modules, build, etc.)
    return { root: this.root, branches: [], files: [] };
  }

  snapshotToPrompt(snapshot: RepoSnapshot): string {
    const branches = snapshot.branches.map(b =>
      `- ${b.name}: ${b.head.slice(0,7)} (${b.dirty ? 'ej committad' : 'ren'})`
    ).join('\n');

    const topFiles = snapshot.files.slice(0, 10).map(f => `- ${f.path}`).join('\n');

    return `## Projektöversikt\nRoot: ${snapshot.root}\n\nBranches:\n${branches}\n\nNyckelfiler:\n${topFiles}`;
  }
}
```

Användning:

```ts
const snapshot = await repoContextProvider.buildSnapshot();
const repoPrompt = repoContextProvider.snapshotToPrompt(snapshot);
```

### 4. PromptContextBuilder

```ts
// prompt-context-builder.ts
export class PromptContextBuilder {
  buildSystemPrompt(opts: {
    baseIdentity: string;
    knowledgeContext: string;
    memoryContext: string;
    repoContext?: string;
    workerContext?: string;
    isVoice?: boolean;
  }): string {
    const { baseIdentity, knowledgeContext, memoryContext, repoContext, workerContext, isVoice } = opts;

    let prompt = baseIdentity;
    prompt += knowledgeContext;
    prompt += memoryContext;
    if (repoContext) prompt += '\n\n' + repoContext;
    if (workerContext) prompt += '\n\n' + workerContext;
    if (isVoice) {
      prompt += '\n\nSvara kortfattat och tydligt, anpassat för uppläsning i mobil.';
    }
    return prompt;
  }
}
```

I orchestratorns `_processChat` i det nya projektet:

```ts
const convCtx = await memoryService.retrieveConversationContext(sessionId, message, 4000);
const memories = await memoryService.retrieveLongTerm(message, complexity === 'complex' ? 10 : 7);
const memoryContext = memoryService.buildProfileContext() + memoryService.formatForPrompt(memories);

const knowledgeContext = knowledgeLoader.buildSystemContext(message, [], isVoice);
const repoSnapshot = await repoContextProvider.buildSnapshot();
const repoContext = repoContextProvider.snapshotToPrompt(repoSnapshot);

const systemPrompt = promptContextBuilder.buildSystemPrompt({
  baseIdentity: BASE_IDENTITY_PROMPT,
  knowledgeContext,
  memoryContext,
  repoContext,
  workerContext: '', // ev. lägg pågående jobb här
  isVoice
});
```

***

2. **Koppla in i din chat‑loop:**
   - På varje request:
     - klassificera (status / conversation / direct),
     - om `direct`:
       - hämta conversation + long‑term‑minne,
       - bygg knowledge + repo‑context,
       - bygg systemprompt,
       - kalla din LLM."



Notera att aktuell repo-index skall skötas av Qwen1.7B (våran lokala modell) och att det inkluderar alla filer etc i repo/branch på ett smart sätt. Samt att Prompt intelligence ska skötas av Gpt-oss-120b 

Detta ska gå att ändra i inställningar. 

Tänk på att få alla modellnamn/modelslugs och priser för in och out (miljoner tokens) för varje modell. och visa in/out priser i dollar på ett bra sätt under modellerna i modellväljaren. 

Samt spåra kostnad i appen, och visa på inställningar i en snygg vy. 


Tänk på att göra projektet med proj, info.plist (korrekt ifylld) etc. 

GÖr en snygg vit premium ikon som passar grekisk gud. 

Allting som behövs för att appen ska köras korrekt. Alla inställningar etc. Samt inställningen att vi inte sysslar med någon kryptering (för att Apple Connect inte ska klaga) 

Börja med att skapa en mapp i projektmappen där du skriver detta som en "User-blueprint" som du kan kolla på vid behov. Sedan gör du en egen "Qwen-blueprint" och sparar som du kan följa.
Sedan gör du en tredje "Readme" och där beskriver du hela appen, filer, funktioner etc. 

Kontrollera när du är klar utifrån bilderna i mappen "Roo" att det är så likt som möjligt. Men med "Ikarus" i samma font och design.

Säkerställ också att Qwen1,7B och Apple on device modellerna funkar korrekt.

Slutligen så kontrollera voice-läget så allt funkar där.

Gör allting på en gång. Men dela upp allting i din plan. Så du systematiskt för allting.
Men när du är klar så skall appen vara produktionsklar. 

Sätt Qwen1.7B som default modell i chatten så länge. 

När du är helt klar så pusha till ett nytt Repo du skapar på GitHub under namnet "Ikarus" "  Pusha också hela projektet till github main.
