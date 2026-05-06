# Ikarus — GPT-blueprint

Senast uppdaterad: 2026-05-06

Detta dokument är en fristående körplan för en modell som inte har någon tidigare kontext. Uppgiften är att färdigställa Ikarus, en SwiftUI/iOS-app som visuellt och interaktionsmässigt replikerar Perplexity-appen, men med Ikarus-branding, OpenRouter som modellgateway, Tavily för webbsökning, lokal Qwen 1.7B, GitHub-integration, iCloud/lokal lagring och voice mode via ElevenLabs + Gemini.

Viktigt: detta är en planeringsblueprint. Den modell som tar över ska implementera först efter att ha läst denna fil och de angivna källorna.

## Klar-markerat 2026-05-06

Följande punkter är utförda i den aktiva Xcode-targeten `Ikarus/ikarus/ikarus` och verifierade med:

`xcodebuild -project Ikarus/ikarus/ikarus.xcodeproj -scheme ikarus -destination 'generic/platform=iOS Simulator' -quiet build`

1. Klar — Xcode-projektet bygger från den aktiva target-mappen `Ikarus/ikarus/ikarus`.
2. Klar — Nyare appkod från rotträdet har synkats in i Xcode-targeten utan att bryta lokal Qwen/llama-infrastrukturen.
3. Klar — Backup av tidigare Xcode-diff sparades till `/tmp/ikarus-xcode-before-new-code.patch`.
4. Klar — `Qwen3-1.7B-Q4_K_M.gguf`, `llama.xcframework`, bridging header och entitlements är kontrollerade och finns kvar.
5. Klar — Buildfel från dubbla modeller, gamla Settings-fält, gammal `ModelSelectorSheet(target:)`, gammal `model.tier`, gamla `BuildStatus`-typer och gammal `generateNews(for:)`-signatur är fixade.
6. Klar — `AIModel.allModels` innehåller 18 modeller och är fortsatt enda datakälla för modellväljaren.
7. Klar — `AIModel` har nu provider-helper och brand color-helper utan att modellväljaren behöver hårdkoda leverantörer.
8. Klar — Canonical lokal modell-id är konsoliderad till `qwen1.7b`, med bakåtkompatibel mapping till GGUF-filen.
9. Klar — `Message.timestamp` är muterbar så streaming kan sätta sluttid utan compile-krock.
10. Klar — `Thread` stödjer code-trådsfält: repo, branch, deep research och push-status.
11. Klar — `Theme` har en samlad palett med bakgrund, surfaces, teal, dark teal, text, divider, border, success, error och warning.
12. Klar — Root-flödet landar direkt i appens chattläge istället för att blockeras av onboarding.
13. Klar — ChatView har toppheader med vänster initialknapp, central Chat/Ikarus Code-toggle och höger Discover-knapp.
14. Klar — Chat empty state visar Ikarus-orb och `Ikarus pro`-branding.
15. Klar — Chat input bar är flytande vit, har `Ställ en fråga...`, plus, modellknapp, filter, mic och mörk teal waveform/send-action.
16. Klar — Plusknappen öppnar en första attachments-dialog för Bild, Kamera och Fil.
17. Klar — Modellknappen öppnar `ModelSelectorSheet` och val uppdaterar samma modellstate som chatten använder.
18. Klar — Settings kan öppna samma modellväljare för chat/code/image/video via binding till StorageService.
19. Klar — CostTrackingView använder `CostTrackerService` och `SessionManager`, inte gamla saknade Settings-fält.
20. Klar — Builden går igenom utan warnings efter första 20%-passet.

## Källor som redan har granskats

1. Läs först `Ikarus/Guide/User-blueprint.md`. Detta är användarens primära kravspecifikation.
2. Läs `Ikarus/Guide/README.md` för projektöversikt.
3. Läs `Ikarus/Guide/Qwen-blueprint.md` för teknisk struktur.
4. Läs `Ikarus/Guide/Sonnet-Plan/DESIGN-SPEC.md` för komprimerade designregler.
5. Läs `Ikarus/Guide/Sonnet-Plan/ARCHITECTURE.md` för föreslagen MVVM-arkitektur.
6. Läs `Ikarus/Guide/Sonnet-Plan/PROGRESS.md` för historisk status, men lita inte blint på att allt där faktiskt är byggt i aktiv target.
7. Använd screenshots i `Ikarus/Guide/Screenshots/` som visuell sanning.
8. Xcode-projektet ligger i `Ikarus/ikarus/ikarus.xcodeproj`.
9. Den aktiva Xcode-targeten `ikarus` använder filsystemssynkad root group `Ikarus/ikarus/ikarus`.
10. Det finns även ett parallellt nyare träd i `Ikarus/` som innehåller fler filer och nyare komponenter, men det är inte den root group som Xcode-targeten bygger från just nu.
11. Körplanen måste därför börja med att bestämma och konsolidera rätt källträd.

## Nuvarande projektstatus

1. Klar — `xcodebuild -project Ikarus/ikarus/ikarus.xcodeproj -scheme ikarus -destination 'generic/platform=iOS Simulator' -quiet build` har körts och den aktiva targeten bygger.
2. Klar — Builden går igenom utan warnings efter att den överflödiga `await`-varningen och deprecated `onChange`-varningen fixades.
3. Klar — Den aktiva targeten bygger från `Ikarus/ikarus/ikarus`, inte från det äldre/parerallella rotträdet `Ikarus/`.
4. Klar — Rotträdets nya komponenter som `RootView`, `MainTabView`, `IkarusOrb`, `ThreadListView`, `ThreadCell`, `NewsCard`, `CategoryTabs`, `FilterSheet`, `GitHubSetupSheet`, `AgentChipBar`, `BuildStatusView`, `MemorySystem`, `SessionManager`, `KnowledgeLoader`, `RepoIndexer` och flera settings-delkomponenter är synkade in i aktiv target.
5. Klar — Aktiv target behåller lokalmodell-infrastrukturen: `LocalModelSession.swift`, `ModelLoadCoordinator.swift`, `LocalModelTuning.swift`, `LocalModelFileResolver.swift`, `SamplingConfig.swift`, `Qwen3-1.7B-Q4_K_M.gguf`, bridging header och `llama.xcframework`.
6. Klar — Kända compile-risker från rotträdet är hanterade: duplicerade Theme-konstanter, `Thread`-init mismatch, mutering av `timestamp`, `ModelSelectorSheet(target:)`, `model.tier`, gamla `BuildStatus`-typer och gamla settings-kostnadsfält.
7. Klar — Aktiv target är fortsatt den säkra basen för implementation; rotträdet ska framåt bara användas som inspirations- och donor-träd efter manuell granskning.

## Huvudmål

1. Appen ska heta Ikarus överallt i UI.
2. Appen ska visuellt ligga mycket nära Perplexity-screenshotsen, men aldrig visa Perplexity som produktnamn i slutlig UI.
3. Primär accentfärg ska vara exakt `#2A7A7F`.
4. Voice-knappen ska använda mörk teal `#38686A`.
5. Bakgrundar ska ligga nära `#F9F9F9`, sheets nära `#F2F1EE`, kort `#FFFFFF`, muted text `#8E8E93`, primär text `#1A1A1A`.
6. Appen ska starta i central chattvy.
7. Headerns mitt ska vara en kapsel-toggle mellan Chat och Ikarus Code.
8. Vänster headerknapp ska vara en initial/avatar som öppnar trådar eller inställningar enligt aktuell vy.
9. Höger headerknapp ska vara discover/nyhetsingång med bild/nyhetsavatar.
10. Inputfältet ska vara ett flytande vitt kort i botten med plus, modellknapp, fokus/filter, mic och waveform/send.
11. Modellväljaren ska hämta modeller dynamiskt från `AIModel.allModels`, inte hårdkoda listan i vyn.
12. Chattsvar ska renderas typografiskt som screenshotsen: ren text, markdown, listor, rubriker, inline code, code blocks, källor och thinking steps.
13. Discover ska visa nyhetskort med bilder, kategoritabbar, filter-sheet och inline-expanderade artiklar.
14. Ikarus Code ska ha GitHub-repo/branch-flöde, agents, buildstatus och push-status.
15. Voice Mode ska ha full-screen overlay med lyssnar/bearbetar/talar states och kopplas till Gemini STT + ElevenLabs TTS.
16. Lagring ska fungera lokalt och via iCloud där projektets entitlements och dataflöde tillåter det.
17. Lokal Qwen 1.7B ska fortsätta vara default där det är möjligt och inte brytas.

## Screenshots som ska användas som facit

1. `IMG_1324.PNG`: tom chatt/startvy med Perplexity Pro-liknande mitttext, topp-toggle, inputbar.
2. `IMG_1325.PNG`: modellväljare-sheet.
3. `IMG_1338.PNG`: Discover-artikel expanderad inline.
4. `IMG_1339.PNG`: filter-sheet för discover.
5. `IMG_1341.PNG`: tom chatt med nedersta chips.
6. `IMG_1343.PNG` och `IMG_1344.PNG`: konversationsvy med toppbar och input.
7. `IMG_1345.jpg`: chattmeddelande med AI-svar, actions och källor.
8. `IMG_1346.jpg`: research/källa-lista och trådliknande sökresultat.
9. `IMG_1347.jpg`: trådlista med sökfält och metadata.
10. `IMG_1414.PNG`: bilagor-sheet.
11. `IMG_1415.PNG` och `IMG_1416.PNG`: AI-svar med markdown, thinking och topbar.
12. `IMG_1462.PNG`: Discover feed med header, kategorier och artikelkort.
13. `IMG_1469.PNG` till `IMG_1472.PNG`: kodläge, bilagor, deep research och chattflöde.
14. `IMG_1641.PNG` och `IMG_1642.PNG`: långa AI-svar med plan/checklistor.
15. `IMG_1643.PNG`: tom startvy med inputbar.
16. `IMG_1644.PNG`: modellväljare med thinking-toggle.
17. `IMG_1645.PNG`: discover-feed med stora bildkort.
18. `IMG_1646.PNG`: filter-sheet med chips.
19. `IMG_1647.PNG`: discover-artikel med bild och text.
20. `IMG_1746.PNG`: modellväljare med vald modell.
21. `IMG_1747.PNG` och `IMG_1748.PNG`: AI-svar med screenshots/bilagor och typografi.
22. `IMG_1749.PNG` till `IMG_1756.PNG`: detaljerad markdown-rendering och bilage-dropdown.
23. `IMG_1757.jpg`: trådvy med flera trådar.
24. `IMG_1758.PNG`: chatt med deep research och tabbar.
25. `IMG_1759.PNG` och `IMG_1760.PNG`: SettingsView, första och andra delen.
26. `IMG_1761.PNG`: bildgenereringsmodell-subvy.
27. `IMG_1762.PNG` och `IMG_1763.PNG`: Anpassa-subvy.
28. `IMG_1764.PNG` och `IMG_1765.PNG`: Minnen-subvy och radera alla-state.
29. `IMG_1766.PNG`: Discover feed.
30. `IMG_1767.PNG` och `IMG_1768.PNG`: filter-sheet med aktiva chips.
31. `IMG_1769.PNG`: expanderad discover-artikel.

## Arbetsprinciper för nästa modell

1. Börja inte med nya features innan du har säkrat källträd, target och build.
2. Använd aktiv target `Ikarus/ikarus/ikarus` som primär implementation om du inte aktivt migrerar projektet.
3. Om du migrerar rotträdet `Ikarus/` till targeten, gör det som en separat fas med build efter varje del.
4. Bevara lokalmodellfiler, `llama.xcframework`, bridging header och model loading-infrastruktur.
5. Radera inte användarens ändringar. Worktree är redan dirty i flera filer.
6. Gör minimala, verifierbara ändringar per fas.
7. Efter varje fas: bygg targeten och fixa compile errors innan nästa fas.
8. UI ska verifieras visuellt i simulator mot screenshots.
9. Ingen Perplexity-branding ska finnas i slutlig UI utöver historiska kommentarer eller blueprint-referenser.
10. När screenshots visar `perplexity`, ersätt det med `Ikarus` och använd `sparkles`/Ikarus-symbolik.
11. När screenshots visar faktiska nyhetsbilder ska appen använda riktiga article images via URL om tillgängligt, annars tydlig placeholder som inte ser trasig ut.
12. När en funktion inte kan bli fullt produktionsklar direkt, lämna en synlig men polerad fallback och dokumentera kvarvarande API-koppling.

## Fas 0 — Säkerhetskopiera läget och välj källträd

1. Kör `git status --short`.
2. Notera befintliga modifierade filer innan du ändrar något.
3. Kör `xcodebuild -project Ikarus/ikarus/ikarus.xcodeproj -scheme ikarus -destination 'generic/platform=iOS Simulator' -quiet build`.
4. Bekräfta att aktiv target fortfarande bygger.
5. Öppna `Ikarus/ikarus/ikarus.xcodeproj/project.pbxproj` och bekräfta att `PBXFileSystemSynchronizedRootGroup` pekar på `ikarus`.
6. Besluta att implementera i `Ikarus/ikarus/ikarus` om inte användaren uttryckligen ber om projektmigrering.
7. Använd rotträdet `Ikarus/` som donor för komponenter, men kopiera inte blint.
8. Skapa en liten intern mapping mellan rotfiler och aktiva target-filer.
9. Kontrollera att `Ikarus/ikarus/ikarus/Models/Qwen3-1.7B-Q4_K_M.gguf` ligger kvar.
10. Kontrollera att `Ikarus/ikarus/ikarus/Vendor/llama.xcframework` ligger kvar.
11. Kontrollera att `SWIFT_OBJC_BRIDGING_HEADER` pekar på `ikarus/Ikarus-Bridging-Header.h`.
12. Kontrollera att entitlements-filen `Ikarus/ikarus/ikarus/Ikarus.entitlements` finns och innehåller iCloud om iCloud ska användas.

## Fas 1 — Konsolidera modeller och app-state

1. Öppna aktiv `Models/AIModel.swift`.
2. Säkerställ exakt 18 modeller från användarens blueprint.
3. Säkerställ att varje modell har `id`, `name`, `openRouterSlug`, `subtitle`, `inputPricePerMillion`, `outputPricePerMillion`, `iconName`, `supportsThinking`, `isPro`, `isMax`, `isLocal`, `provider`.
4. Säkerställ default-modell `qwen1.7b` om användaren kräver det.
5. Lös mismatch mellan `AIModel.defaultModel.id == "qwen1.7b"` och `LocalModelService.modelId == "qwen3-1.7b-local"`.
6. Välj en canonical lokal modell-id och skapa mapping till fysisk GGUF-fil.
7. Behåll `ModelProvider` och `brandColor` om aktiv UI använder detta.
8. Lägg till helpers för badges utan att kräva obefintligt `tier` om det inte redan finns.
9. Lägg inte modellistan i `ModelSelectorSheet`.
10. Öppna `Models/Settings.swift`.
11. Säkerställ att `selectedModelId`, `codeModelId`, `imageGenModelId`, `videoGenModelId`, `theme`, `language`, `voiceId`, `incognitoMode`, `pushNotifications`, `mapProvider`, `memoryEnabled`, `memorySearchEnabled`, `customInstructions`, `profession`, `answerLength`, `answerFormat`, `totalCost`, `dailyCosts`, `monthlyCosts` finns.
12. Säkerställ att settings default pekar på giltiga model ids.
13. Öppna `Models/Message.swift`.
14. Om appen behöver uppdatera timestamp efter streaming: gör `timestamp` till `var` eller ändra anropskod så den inte muterar ett `let`.
15. Säkerställ attachment-modell med filnamn, typ, thumbnail, data/URL om filer ska kunna skickas.
16. Säkerställ source-modell för Tavily/OpenRouter-källor.
17. Öppna `Models/Thread.swift`.
18. Säkerställ att `Thread` init-signaturer matchar alla callers i ChatView, ThreadView och CodeView.
19. Lägg till fält för code-trådar: `isCodeThread`, `repoName`, `branchName`, `hasDeepResearch`, `isPushed`.
20. Skriv migrationssäker Codable-dekodning om befintliga UserDefaults-data kan sakna nya fält.

## Fas 2 — Konsolidera tema/designsystem

1. Öppna aktiv `App/Theme.swift`.
2. Ta bort eventuella duplicerade static constants innan de orsakar compile-risk.
3. Skapa en enda färgpalett med `background`, `surface`, `surfaceGray`, `surfaceOffset`, `teal`, `tealDark`, `textPrimary`, `textSecondary`, `textMuted`, `textFaint`, `divider`, `border`, `success`, `error`, `warning`.
4. Behåll befintliga namn som redan används brett, men lägg till alias om nya komponenter behöver annan semantik.
5. Definiera fonts enligt screenshots: nav title 17 semibold, body 16 regular, subtitle 14 regular, caption 13, meta 12, mono 14.
6. Definiera standardradier: cards 12, input 24-28, sheets 22, pills full/capsule.
7. Definiera standardskuggor för inputbar, cards och floating overlays.
8. Lägg animation constants: spring för sheets/chips, shimmer, pulse.
9. Skapa model brand colors men använd verkliga assetbilder när de finns.
10. Säkerställ att appen inte blir för lila, för beige eller för blå-slate; teal ska vara accent, inte hela paletten.

## Fas 3 — Root navigation och tabstruktur

1. Bestäm om appen ska använda aktiv `ContentView` med fullScreenCover eller rotträdets `RootView`/`MainTabView`.
2. Slutmålet ska vara Perplexity-liknande: primär första skärm är Chat, inte en stor onboarding eller marketing.
3. Om onboarding behålls, gör den enkel och möjlig att hoppa över, men låt default utvecklarflöde landa i chatten.
4. Headerns mitt-toggle ska växla Chat/Ikarus Code inom chattytan, inte nödvändigtvis som en separat tab.
5. Trådar ska vara åtkomliga via header/avatar eller bottom tab enligt screenshot.
6. Discover ska öppnas via höger headerknapp och/eller egen tab beroende på befintlig navigation.
7. Settings ska presenteras som modal sheet från avatar/settings-ingången.
8. Undvik fem standard-iOS-tabbar om det gör appen mindre lik screenshotsen.
9. Kontrollera att navigationen fungerar på iPhone 15 Pro och mindre skärmar.
10. Bygg efter navigationfasen.

## Fas 4 — Chat empty state och header

1. Implementera tom chattvy enligt `IMG_1324.PNG`, `IMG_1341.PNG` och `IMG_1643.PNG`.
2. Bakgrund `#F9F9F9`.
3. Header under statusbar med tre zoner: vänster initial-cirkel, mitt segmented capsule, höger discover-avatar/nyhetsbild.
4. Vänster knapp: cirkel 40-44 pt, ljus bakgrund, initial från användare eller fallback `S`.
5. Mitt-toggle: capsule med två ikoner, aktiv chat ikon i vit kapsel med mjuk skugga.
6. Höger ikon: cirkulär nyhetsbild eller newspaper/photo fallback.
7. Empty center: text `Ikarus pro` eller Ikarus orb enligt vald branding, med "Ikarus" mörk och "pro" ljusare.
8. Om glossy text används: animera subtilt, inte distraherande.
9. Premium orb om den används: teal sfär, aurora/ringar, pulsande glansljus, djupgradient.
10. Kontrollera att text/orb är centrerad men inte krockar med inputfältet.
11. Inga in-app instruktionstexter om hur appen används.

## Fas 5 — Chat input bar

1. Implementera flytande vit inputbar enligt screenshots.
2. Container: vit, corner radius 24-30 pt, shadow `0 4 20 rgba(0,0,0,0.08)`, padding ca 16.
3. Övre rad: placeholder `Ställ en fråga...` eller textfält med 16-17 pt text.
4. Textfält ska växa till max 6 rader och hantera keyboard utan att hoppa konstigt.
5. Undre rad: plus-knapp, modellknapp, spacer, fokus/filter, mic, waveform/send.
6. Plus-knapp: rund, ljusgrå bakgrund, SF Symbol `plus`.
7. Modellknapp: cirkulär bild/ikon för vald modell, inte textpill om screenshots kräver cirkel.
8. Modellknappen ska öppna `ModelSelectorSheet`.
9. Fokus/filter-knapp: `slider.horizontal.3` eller screenshot-nära symbol.
10. Mic-knapp ska öppna voice mode eller recording state.
11. Waveform-knapp ska vara teal/dark teal med vit ikon när input är tom.
12. När text finns ska primär action kunna vara send-knapp.
13. Lägg till attachment sheet från plus-knappen: Bild, Kamera, Fil och eventuellt källa/webb.
14. Attachment sheet ska matcha `IMG_1414.PNG`.
15. Koppla PhotosPicker, camera permission och document picker först när build är stabil.
16. Kontrollera hit targets minst 44 pt där möjligt.

## Fas 6 — Modellväljare

1. Använd `AIModel.allModels` som enda datakälla.
2. Ta bort hårdkodade modeller i vyn.
3. Sheet bakgrund `#F2F1EE`, topphörn ca 20-22 pt.
4. Lägg handle 36x4 pt.
5. Header med titel `Modeller` eller `Välj modell` och x-knapp.
6. Modellrader i vitt kort.
7. Varje rad: modellikon 28-40 pt, namn 15-16 semibold, subtitle 12-13 muted, badge och checkmark.
8. Om `supportsThinking == true`, visa thinking-toggle för vald modell eller i radens expanded state enligt screenshots.
9. Premium/max badge ska vara liten teal/max-pill.
10. Bock ska visas på vald modell.
11. Val ska uppdatera samma state/settings som chatten använder.
12. Om öppnad från settings ska target kunna vara chat/code/image/video utan annan separat modellista.
13. Om image/video-modeller saknas, skapa separata typed lists i model/settings-lagret men återanvänd row UI.
14. Lägg sökfält bara om det inte stör screenshot-likheten; screenshots visar ofta ingen tung sökbar.
15. Visuell QA mot `IMG_1325.PNG`, `IMG_1644.PNG`, `IMG_1746.PNG`.

## Fas 7 — Chat streaming och AI-koppling

1. Chat ska använda vald modell manuellt, inte alltid AgentRouter.
2. AgentRouter ska bara styra Ikarus Code eller explicit auto-läge.
3. Om selected model är lokal Qwen: använd `LocalModelService.generateStreaming` eller `generateResponse`.
4. Om selected model är Apple On-Device: skapa tydlig service/fallback.
5. Om selected model är remote: använd `OpenRouterService.streamChatCompletion`.
6. Kontrollera att OpenRouter request har `Authorization`, `HTTP-Referer`, `X-Title`, `Content-Type`.
7. Streaming ska uppdatera assistant message med token chunks.
8. Reasoning/thinking från OpenRouter ska inte blandas in som vanlig text om appen kan rendera thinking separat.
9. Skapa `ThinkingStep` state under generering om modellen stöder thinking.
10. `onComplete` ska få usage om API returnerar det. Om streaming inte returnerar usage, räkna inte falska kostnader.
11. CostTracker ska uppdateras endast med verklig eller rimligt uppskattad usage.
12. Errors ska visas polerat i chatten, inte bara `Fel: ...`.
13. När svar är klart ska thread sparas/uppdateras.
14. Incognito mode ska inte spara thread/minne.
15. Chat ska kunna starta från befintlig thread.
16. Build och testa med en mockad service om API-nycklar saknas.

## Fas 8 — MessageBubble och markdown-rendering

1. AI-svar ska inte ha stor bubbla; rendera som ren text på bakgrund.
2. User messages ska vara högerställda, gärna ljus pill/bubble enligt screenshots; om teal känns för avvikande, matcha Perplexity med ljusare user bubble.
3. Implementera markdown parser/rendering tillräckligt för rubriker, fetstil, kursiv, bullets, numrerade listor, inline code, fenced code blocks och länkar.
4. Rubriker: H2 ca 17 pt bold, H3 ca 16 pt semibold.
5. Brödtext: 16 pt, radavstånd ca 1.5.
6. Inline code: SF Mono ca 14 pt, ljusgrå bakgrund `#F0EFEB`, 2x5 pt padding, radius 4-5.
7. Code blocks: mörk eller screenshot-nära bakgrund, language header, copy button.
8. Bullets: indrag ca 18 pt, gap 6-8 pt.
9. Nested bullets ska inte spränga layout på mobil.
10. ThinkingStepsView ska visas ovanför assistant content.
11. Sources/actions footer: dela, regenerera, kopiera, källa-count.
12. Attachment pill i user message: paperclip, `N bilagor`, chevron.
13. Attachment expanded dropdown: vit floating lista, file rows, separators.
14. Text ska vara selectable där det är rimligt.
15. Kontrollera mot screenshots `IMG_1749.PNG` till `IMG_1756.PNG`.

## Fas 9 — Thinking steps

1. Header: `N steg slutförda` plus chevron.
2. Höger badge: `✦ Ikarus`, teal symbol och mörk text.
3. Expanded list: ikon `arrow.2.squarepath`, text 16 pt muted.
4. Gap mellan steg ca 16 pt.
5. Active/live step ska pulsera subtilt.
6. Collapse animation med ease/spring ca 250 ms.
7. Ingen tung border om screenshot visar ren yta; använd off-white bakgrund.
8. Visa endast thinking steps för assistant.
9. Skapa mock steps om remote reasoning saknas men modellen stöder thinking.
10. Visuell QA mot `IMG_1339.PNG`, `IMG_1415.PNG`, `IMG_1416.PNG`.

## Fas 10 — Thread-vy

1. Implementera `ThreadListView` i aktiv target om den saknas.
2. Header enligt `IMG_1347.jpg` och `IMG_1757.jpg`: gear/settings vänster, user-id centrerad, arrow/new höger.
3. Search field `Sök trådar`, pill, ljusgrå bakgrund.
4. Lista utan tunga kort och utan separatorer om screenshot visar whitespace separation.
5. Thread cell: title 16 semibold, preview 14-15 muted, metadata row med clock och time ago.
6. Deep research badge ska vara teal text/symbol utan tung bakgrund om screenshot kräver det.
7. Ellipsis-knapp höger per thread.
8. Ny tråd-knapp ska skapa tom ChatView.
9. Trådar ska filtreras mellan chat och code när code mode är aktivt.
10. Tryck på thread ska öppna ChatView med befintliga messages.
11. Delete/rename kan ligga i ellipsis menu.
12. Persistens ska gå via StorageService.
13. Kontrollera att timeAgoDisplay är svensk och stabil.

## Fas 11 — Settings-vy

1. Settings ska presenteras som bottom sheet/modal med ljusgrå bakgrund `#F2F1EE`.
2. Header: x-knapp vänster, titel `Inställningar` centrerad.
3. Kontorad: avatar 52 pt, användar-id/namn, `Hantera konto`.
4. Grupper i vita kort med radius 12.
5. Rader ska ha ca 50-54 pt höjd, separatorer och SwiftUI toggles.
6. Grupp 1: Inkognitoläge, Ikarus/Pro status, användning/krediter, ordrar.
7. Grupp 2: Tema & appikon, Bildgenereringsmodell, Videogenereringsmodell.
8. Grupp 3: Appspråk, Röst & språk.
9. Grupp 4: Anpassa, tvåfaktorsautentisering, uppgifter, pushnotiser, kartleverantör, anslutningar.
10. Hjälp & Support och Följ oss ska vara lägre sektioner.
11. Ta bort eller döp om API-key-rader som visar OpenAI/Perplexity om de inte matchar Ikarus-krav.
12. Om API key UI behövs: använd OpenRouter, Tavily, GitHub, ElevenLabs, Gemini.
13. Subvy Bildgenereringsmodell ska matcha `IMG_1761.PNG`.
14. Lägg till subvy Videogenereringsmodell med samma mönster.
15. Anpassa-subvy ska matcha `IMG_1762.PNG` och `IMG_1763.PNG`.
16. Minnen-subvy ska matcha `IMG_1764.PNG` och `IMG_1765.PNG`.
17. CostTrackingView ska matcha krav på användning/krediter.
18. Alla settings ska skrivas till StorageService.
19. Settings UI ska inte krascha om modell-id saknas.

## Fas 12 — Discover/Upptäck

1. Header: back arrow, titel `Upptäck`, sökikon och filterikon.
2. Kategoritabbar sticky under header: `För dig`, `Toppnyheter`, `Tech & Science`, `Business`, fler.
3. Aktiv tab: 15 pt semibold teal, underline 2 pt.
4. Feed ska vara kant-till-kant eller nära screenshot; undvik överdrivna floating cards.
5. Första artikelkort: fullbredd 16:9-bild, watermark `✦ Ikarus`, title, ingress, metadata, lyssna/dela/ellipsis.
6. Övriga kort: liknande men eventuellt något kortare bild.
7. Tryck på kort ska expandera inline i feeden, inte nödvändigtvis sheet.
8. Expanded artikel ska visa full rubrik, ingress, bullet summary, action pills `Följdfråga` och `Fullständig rapport`, footer.
9. FilterSheet ska matcha `IMG_1339.PNG`, `IMG_1646.PNG`, `IMG_1767.PNG`, `IMG_1768.PNG`.
10. Filter chips ska ha inactive grey och active teal med `+` prefix.
11. NewsGenerationService ska använda Tavily först och Qwen1.7B för artikeltext.
12. Artikelstruktur ska vara `What`, `Context`, `Why`, `Impact`, `Next`.
13. Om lokal modell inte är laddad ska service visa fallback men inte blockera UI.
14. Ersätt `picsum.photos` med verkliga Tavily/source images om API-resultat ger bild.
15. Använd `AsyncImage` med placeholder och failure state.
16. Kontrollera Swedish copy: `Upptäck`, `För dig`, `Visa mer`, `Lyssna`.

## Fas 13 — Tavily och nyhetsgenerering

1. Öppna `Services/TavilyService.swift`.
2. Kontrollera att nyckel hämtas från `IKARUS_TAVILY_KEY`.
3. Kontrollera request body och endpoint.
4. Normalisera Tavily-resultat till title, url, content/snippet, imageURL om möjligt.
5. Skapa timeout och error handling.
6. Öppna `NewsGenerationService.swift`.
7. Gör `generateNews(for:)` och `generateNews(category:)` konsekventa.
8. Använd Qwen local service för att skriva svenska artiklar.
9. Cachea artiklar per kategori.
10. Spara genererade artiklar lokalt för snabb öppning.
11. Lägg refreshable utan att skapa duplicate articles.
12. Sätt max artiklar per kategori för prestanda.

## Fas 14 — Voice mode

1. VoiceModeView ska vara full-screen overlay.
2. Stängknapp uppe höger.
3. Stor teal pulsande orb/cirkel.
4. States: `Lyssnar...`, `Bearbetar...`, `Talar...`, error/permission.
5. Använd `AVAudioSession` korrekt för recording/playback.
6. GeminiService ska hantera STT med `IKARUS_GEMINI_KEY`.
7. ElevenLabsService ska hantera TTS med `IKARUS_ELEVENLABS_KEY`.
8. Voice mode ska kunna skicka transkriberad text till samma chat send flow.
9. Assistant svar ska kunna spelas upp med ElevenLabs.
10. Om API-nycklar saknas: visa polerat fel med inställningsväg.
11. Lägg permissions i Info.plist/build settings: microphone, speech om behövs.
12. Kontrollera mot `IMG_1470.PNG`.

## Fas 15 — Ikarus Code: entry och repo setup

1. Code mode aktiveras från headerns Chat/Code-toggle.
2. Vid första aktivering utan repo ska bakgrund dimmas och GitHub Setup Sheet visas.
3. GitHub Setup Sheet: titel `Anslut repo`, subtitle, repo-väljare, branch-väljare, arbetsläge, confirm button.
4. Repo-väljare ska använda GitHubService.fetchRepos.
5. Branch-väljare ska använda GitHubService.fetchBranches.
6. Arbetsläge: aktuell branch eller skapa ny branch.
7. Confirm button: `Klona och starta`, loading state `Klonar...`, progress.
8. Efter setup ska code chat öppnas.
9. Om GitHub token saknas ska sheet visa setup state med tydlig keychain/settings-koppling.
10. Kontrollera mot `IMG_1347.jpg`, `IMG_1462.PNG`, `IMG_1472.PNG`.

## Fas 16 — Ikarus Code: agents och chat

1. Agent chips: `AUTO ✦`, `Architect`, `Coder`, `Debug`, `Plan`, `Chat`.
2. Active chip: teal bg, vit text.
3. Inactive chip: ljusgrå bg, mörk text.
4. Long press på chip kan öppna modellväljare filtrerad per agent.
5. AUTO routing ska använda klassificering, inte bara keyword heuristics om OpenRouter finns.
6. Agent defaults: Architect Qwen3.6 Plus, Coder Deepseek V4 Flash, Debug Deepseek V4 Pro, Plan Qwen3.6 Plus, Chat GPT-OSS-120B.
7. Systemprompts ska ligga i `SystemPrompts.swift` och inkludera repo/branch/context placeholders.
8. Repo context ska byggas från RepoIndexer.
9. Code chat ska visa repo/branch statusrad.
10. Push status pill: `Ej pushat` röd/rosa eller `Pushat` grön.
11. Build status row: building/success/failure enligt screenshots.
12. Push button ska visa states: `Push`, `Pushar...`, `Pushat`.
13. Build fail ska kunna aktivera Debug-agent med loggkontext.
14. Code threads ska sparas separat från vanliga chat threads.
15. Multi-branch code threads ska kunna öppnas från thread list.

## Fas 17 — GitHub-integration

1. Nuvarande GitHubService simulerar clone/push/build; byt till verklig implementation stegvis.
2. Behåll mock fallback bakom protokoll eller feature flag.
3. Hämta token från `IKARUS_GITHUB_TOKEN`.
4. Fetch repos och branches via GitHub REST.
5. Kloning i iOS app är svårt; besluta om GitHub API-baserad filoperation, libgit2, backend eller begränsad integration.
6. Om shell/git inte är tillgängligt i iOS sandbox, dokumentera och bygg API-baserat arbetsflöde.
7. Implementera read file/list tree via GitHub API.
8. Implementera branch creation via Git refs API.
9. Implementera commit via Git Trees/Blobs/Commits/Refs API.
10. Implementera push-status som "local pending changes" i appens modell.
11. Build trigger via GitHub Actions workflow dispatch om repo stöder det.
12. Build log via Actions API.
13. Error handling för private repos, rate limit och missing scopes.

## Fas 18 — Repo-indexering och context

1. Skapa/portera `RepoIndexer.swift` till aktiv target om saknas.
2. Indexera file tree, språk, storlekar, viktiga config-filer.
3. Identifiera stack: iOS/Swift, Node, Python, etc.
4. Läs senaste commits om GitHub API tillåter.
5. Skapa RepoSnapshot och lagra per code thread.
6. Bygg kort repo summary för systemprompts.
7. Skapa sökfunktion för filnamn och innehåll.
8. Om lokal Qwen finns: använd den för sammanfattning av repo.
9. Hantera stora repos med budget och chunking.
10. Uteslut binärer och stora filer.

## Fas 19 — Storage, iCloud och minne

1. StorageService ska vara single source of truth för settings, threads, memories och articles cache.
2. UserDefaults är okej för små settings, men threads/messages bör kunna ligga i filer om de växer.
3. Implementera iCloud KV store för settings.
4. Implementera iCloud Documents eller ubiquity container för threads om entitlement fungerar.
5. Lägg konfliktstrategi: senaste timestamp vinner för settings, merge per thread id för threads.
6. Incognito mode ska stänga av thread/minne-save.
7. MemorySystem ska spara fakta kategoriserat och kunna radera alla.
8. SessionManager ska kunna sammanfatta lång historik.
9. KnowledgeLoader ska läsa statiska MD-filer om sådana läggs till.
10. Settings toggles för memory ska faktiskt påverka retrieval/saving.
11. Minnen-subvyn ska visa kategori, datum, text, ellipsis och delete/all-delete.

## Fas 20 — API keys och Keychain

1. KeychainService ska importera Security i de filer där SecItem används.
2. Nycklar: `IKARUS_OPENROUTER_KEY`, `IKARUS_TAVILY_KEY`, `IKARUS_GITHUB_TOKEN`, `IKARUS_ELEVENLABS_KEY`, `IKARUS_GEMINI_KEY`.
3. Settings ska visa rätt provider-namn.
4. Spara nycklar i Keychain, inte UserDefaults.
5. Visa masked key och connection status.
6. Lägg test connection per provider om möjligt.
7. Fel vid saknad key ska visa tydliga men korta meddelanden.
8. Läs inte från Navi-v7 direkt i appen; migrera nycklar manuellt eller via dokumenterad keychain-key om de finns på enheten.

## Fas 21 — Local Qwen 1.7B

1. Bevara `Qwen3-1.7B-Q4_K_M.gguf`.
2. Bevara llama bridge och xcframework.
3. Lös canonical id mellan UI och LocalModelService.
4. `LocalModelFileResolver` ska hitta modellen i bundle eller documents.
5. Load ska ske lazy eller vid app start enligt prestanda.
6. Visa loading state om lokal modell laddar.
7. Unload timer ska inte avbryta aktiv generation.
8. Streaming tokens ska fungera i chat UI.
9. Context size och max tokens ska vara säkra på iPhone.
10. Om modellen saknas, visa tydligt fel och fortsätt med remote-modell om användaren väljer en.

## Fas 22 — Costs

1. CostTrackerService ska få model, inputTokens, outputTokens och datum.
2. Kostnad ska summeras total, daily, monthly.
3. Lokala modeller ska kosta 0.
4. OpenRouter usage ska parsas om response innehåller usage.
5. Vid streaming utan usage: överväg uppskattning via textlängd men markera som uppskattad.
6. Settings cost view ska visa total och månad.
7. Kostnader ska sparas i settings eller separat storage.
8. Reset data ska rensa kostnader efter confirmation.

## Fas 23 — Assets och modellbilder

1. Modellknappar ska se ut som respektive modell/provider så långt asset-rättigheter och projektassets tillåter.
2. Undvik att använda SF Symbol med namn som inte finns; fallback måste vara säker.
3. Lägg provider assets i Assets.xcassets om möjligt: ChatGPT/OpenAI, Claude/Anthropic, Gemini/Google, DeepSeek, Qwen, MiniMax, Llama/Meta, Kimi, Grok/xAI, Apple, Local.
4. Om exakta logotyper inte får användas, skapa stiliserade men igenkännbara neutrala icons.
5. AppIcon ska vara Ikarus, inte Perplexity.
6. Discover image placeholders ska vara visuellt lugna och inte mörka/blurred.
7. Alla assets ska finnas i aktiv targetens `Assets.xcassets`.

## Fas 24 — Xcode config

1. Deployment target ska vara iOS 17+ enligt blueprint.
2. App display name ska vara Ikarus.
3. Bundle id kan vara nuvarande `FuturaLuna.ikarus` om inte användaren ändrar.
4. `ITSAppUsesNonExemptEncryption = NO`.
5. Lägg microphone usage description.
6. Lägg camera/photo/document permissions där de behövs.
7. Lägg iCloud capability/entitlement om storage kräver det.
8. Kontrollera Swift version och actor isolation efter ändringar.
9. Kontrollera att nya filer inkluderas i file-system-synced target.
10. Kör build efter varje configändring.

## Fas 25 — Visuell QA

1. Kör appen i simulator, i första hand iPhone 15 Pro eller motsvarande.
2. Ta screenshots av tom chatt, modell-sheet, chatt med svar, thread list, settings, discover, filter sheet, expanded article, voice mode, code setup och code chat.
3. Jämför mot screenshots i `Ikarus/Guide/Screenshots`.
4. Kontrollera att text inte överlappar inputbar eller header.
5. Kontrollera att långa svenska ord inte spränger knappar/cards.
6. Kontrollera light mode först.
7. Kontrollera keyboard behavior.
8. Kontrollera scroll-to-bottom vid streaming.
9. Kontrollera sheet detents och drag indicator.
10. Kontrollera att tap targets känns iOS-native.
11. Kontrollera att `Ikarus` ersätter `perplexity`.
12. Kontrollera att appen känns minimal, rundad, mjuk och inte som standard demo.

## Fas 26 — Test och verifiering

1. Kör `xcodebuild -project Ikarus/ikarus/ikarus.xcodeproj -scheme ikarus -destination 'generic/platform=iOS Simulator' build`.
2. Kör unit tests om de finns.
3. Lägg små tests för model lookup, settings encoding, thread encoding och cost calculation om testtargeten är praktisk.
4. Testa appen utan API keys.
5. Testa appen med bara OpenRouter key.
6. Testa appen med lokal Qwen.
7. Testa Tavily failure.
8. Testa GitHub token saknas.
9. Testa voice permissions denied.
10. Testa incognito save disabled.
11. Testa iCloud unavailable fallback.
12. Kontrollera minnesläckor och main-thread warnings i streaming om möjligt.

## Fas 27 — Slutlig polish

1. Ta bort dead code som inte används efter konsolidering.
2. Lämna inte dubbla `ContentView`-flöden som konkurrerar.
3. Lämna inte både `ThreadView` och `ThreadListView` om de gör samma sak utan tydlig roll.
4. Lämna inte mockade "Perplexity" labels.
5. Lämna inte `picsum.photos` som permanent nyhetsbildkälla om Tavily kan ge bilder.
6. Lämna inte API keys UI med fel providers.
7. Lämna inte TODO-kommentarer som enda implementation för kärnkrav.
8. Uppdatera `Ikarus/Guide/README.md` om projektets verkliga struktur ändras.
9. Uppdatera denna GPT-blueprint eller skapa progressfil om stora avvikelser görs.
10. Kör sista build.
11. Sammanfatta exakt vilka filer ändrades, vad som är klart och vad som återstår.

## Prioriterad genomförandeordning

1. Konsolidera aktiv target och donor-träd.
2. Säkerställ modeller/settings/message/thread compile-kontrakt.
3. Säkra Theme/designsystem.
4. Bygg chattens header, empty state och inputbar.
5. Bygg modellväljaren korrekt.
6. Bygg message rendering och thinking/attachments.
7. Koppla chat streaming till local/remote models.
8. Bygg thread list.
9. Bygg settings och subviews.
10. Bygg discover feed/filter/expanded article.
11. Koppla Tavily + Qwen news generation.
12. Bygg voice mode.
13. Bygg Ikarus Code setup/agents/status.
14. Gör GitHub integration verkligare stegvis.
15. Gör storage/iCloud/memory robust.
16. Lägg assets och app icon.
17. Kör visuell QA och build/test.

## Kända risker

1. Aktiv target och rotträd skiljer sig. Största risken är att implementera i fel träd.
2. Lokal modell-infrastruktur kan brytas om rotträdet kopieras över aktiv target.
3. Modellnamn och OpenRouter slugs i blueprint kan vara framtids-/placeholder-namn. Verifiera mot OpenRouter innan produktionstest, men ändra inte användarens önskade UI-namn utan beslut.
4. iOS-appar kan inte använda shell/git som en desktop-agent. GitHub Code-funktionen måste sannolikt bygga på GitHub API eller backend.
5. Exakta provider-logotyper kan ha varumärkes-/assetfrågor; använd neutrala stiliserade assets om nödvändigt.
6. Streaming usage från OpenRouter kan saknas.
7. Voice mode kräver permissions och API key setup för att kunna testas fullt.
8. iCloud kräver rätt entitlement och Apple account/capability setup.
9. Large GGUF och xcframework kan göra repo/build tungt; undvik onödiga kopior.
10. Screenshots visar Perplexity-copy; slutlig Ikarus UI ska vara brandad som Ikarus.

## Definition of Done

1. Aktiv Xcode-target bygger utan fel.
2. Appen öppnar till en Ikarus/Perplexity-lik central chattskärm.
3. Chat/Code-toggle fungerar.
4. Inputbar matchar screenshots och öppnar attachments, model selector och voice mode.
5. Modellväljaren visar alla modeller från `AIModel.allModels` och sparar vald modell.
6. Chatt kan skicka via lokal Qwen eller OpenRouter beroende på vald modell.
7. AI-svar renderar markdown, thinking steps, sources och attachments enligt screenshots.
8. Threads sparas och kan öppnas igen.
9. Discover visar bildkort, kategorier, filter och inline-expanderad artikel.
10. Settings visar Perplexity-lik layout men Ikarus-branding.
11. Voice mode visar korrekt UI och hanterar missing keys/permissions.
12. Ikarus Code visar repo setup, agent chips, branch/push/build UI.
13. Keychain keys används för OpenRouter, Tavily, GitHub, ElevenLabs och Gemini.
14. Lokal/iCloud storage har rimlig fallback.
15. Inga slutliga UI-strängar säger Perplexity där appen ska säga Ikarus.
16. Visuell QA är gjord mot screenshots.
