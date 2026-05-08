# Implementation Plan - Qwen-7maj Branch

## 1. Goal
Implement all user-requested modifications to the Ikarus iOS app, covering Discovery/News, Chat, Code View, RootView, Media View, Settings, Local Models, and Voice Mode.

---

## 2. Current Situation
The app is functional but has several UX/UI issues:
- News articles are generated on-demand (slow, user sees loading)
- Article detail opens as a sheet (not fullscreen)
- Chat shows three static dots while thinking (not informative)
- Chat responses can be slow
- Keyboard overlaps text input in Code and Media views
- RootView has an "ugly" orb animation
- Settings has a random username and unnecessary button
- Qwen1.7B has evaluation errors
- Voice Mode has an "ugly" orb design

---

## 3. Files to Change (in order)

### 3.1 Ikarus/App/IkarusApp.swift
**Change**: Add news pre-generation trigger on app launch
**Why**: So articles are ready when user opens Discovery view
**How**: 
- In `IkarusApp` init or `onAppear`, call `NewsGenerationService.shared.preGenerateAllCategories()`
- Add a new `preGenerateAllCategories()` method to NewsGenerationService that fires off generation for all categories in parallel

### 3.2 Ikarus/Services/NewsGenerationService.swift
**Change**: Add `preGenerateAllCategories()` method
**Why**: Enable pre-generation of news for all categories on app launch
**How**:
- Create method that iterates all categories and calls `generateNews(category:forceRefresh:true)` in parallel
- Use `Task.detached` with `async let` for parallel execution

### 3.3 Ikarus/Views/Discover/DiscoverView.swift
**Change**: Change ArticleDetailView from `.sheet` to fullscreen navigation
**Why**: User wants fullscreen view with back arrow like thread view
**How**:
- Replace `.sheet(item: $selectedArticle)` with `NavigationLink` or `.fullScreenCover`
- Add a back button in ArticleDetailView that dismisses the view
- Use `@Environment(\.dismiss)` for the back action

### 3.4 Ikarus/Views/Chat/MessageBubble.swift
**Change**: Replace static three dots with thinking steps display
**Why**: User wants to see three thinking steps with glowing text
**How**:
- When `isStreaming && content.isEmpty`, instead of showing three animated dots, show the thinking steps
- Add a glow effect to the thinking step text using `.shadow(color: .teal, radius: 4)`
- The thinking steps are already managed in ChatView via `thinkingLabels` array

### 3.5 Ikarus/Views/Chat/ChatView.swift
**Change**: Fix thinking steps display and performance
**Why**: 
- Three static dots need to be replaced with thinking steps
- Switching views and coming back shows answers suddenly (state loss issue)
- Performance issues with slow responses
**How**:
- Pass `thinkingLabels` array to MessageBubble for display during streaming
- Add `.onDisappear` handler to preserve state when view switches
- Investigate OpenRouterService streaming for performance bottlenecks
- Ensure `@State` variables are properly preserved across view transitions

### 3.6 Ikarus/Views/Code/CodeView.swift
**Change**: Fix keyboard overlapping text input
**Why**: Keyboard covers the text input area
**How**:
- Review `codeInputBottomPadding` and `codeInputReserveHeight` calculations
- Ensure `.ignoresSafeArea(.keyboard, edges: .bottom)` is properly configured
- Add a minimum padding that accounts for keyboard height
- Use `ScrollViewReader` to scroll to input when keyboard appears

### 3.7 Ikarus/Views/Media/MediaView.swift
**Change**: Fix keyboard overlapping text input
**Why**: Same issue as CodeView
**How**:
- Review `mediaInputBottomPadding` function
- Ensure proper safe area handling
- Add ScrollViewReader for auto-scroll

### 3.8 Ikarus/Views/RootView.swift
**Change**: Redesign OnboardingView orb to be beautiful and consistent
**Why**: Current orb is described as "ugly"
**How**:
- Replace the simple Circle with a more sophisticated design
- Use a combination of gradients, blur effects, and subtle animations
- Match the app's teal color scheme (#2A7A7F)
- Add a subtle pulsing animation that feels "alive"

### 3.9 Ikarus/Views/Settings/SettingsView.swift
**Changes**:
1. Change "s54xksdn7y72470" to "Ted Svärd" (line 121)
2. Remove "Hantera konto" button (line 124)
3. Add AI-generated user summary box
**How**:
- Hardcode "Ted Svärd" as the display name
- Remove the "Hantera konto" HStack
- Add a new section with a themed box that shows AI-generated summary
- Create a `UserSummaryService` that calls OpenRouter with gpt-oss-120b to generate a summary based on user's usage patterns
- Generate summary on app launch, cache it

### 3.10 Ikarus/Services/LocalModelService.swift
**Change**: Fix Qwen1.7B evaluation errors
**Why**: User reports evaluation errors with Qwen1.7B
**How**:
- Review `qwenResponse()` and `qwenStreamingResponse()` methods
- Add better error handling and fallback mechanisms
- Ensure model is properly loaded before evaluation
- Add retry logic for failed evaluations
- Log errors for debugging

### 3.11 Ikarus/Views/Voice/VoiceModeView.swift
**Change**: Redesign orb from "ugly" to living sphere
**Why**: Current design is not appealing
**How**:
- Replace current orb with a more sophisticated design
- Use SF Symbols or custom shapes to create a "living sphere" effect
- Add subtle particle effects or glow
- Maintain the waveform animation but integrate it better
- Use the app's teal color scheme

### 3.12 Ikarus/Intelligence/PromptIntelligence.swift
**Change**: Ensure thinking labels are properly formatted for display
**Why**: Thinking labels need to work with the new display format
**How**:
- Review `thinkingLabels()` function
- Ensure returned labels are suitable for the glowing text display

---

## 4. Detailed Implementation Order

### Phase 1: Core Fixes (Priority: High)
1. **News Pre-generation** (IkarusApp.swift + NewsGenerationService.swift)
2. **Fullscreen Article View** (DiscoverView.swift)
3. **Settings Modifications** (SettingsView.swift)
4. **Keyboard Fixes** (CodeView.swift + MediaView.swift)

### Phase 2: Visual Improvements (Priority: Medium)
5. **Thinking Steps Display** (MessageBubble.swift + ChatView.swift)
6. **RootView Redesign** (RootView.swift)
7. **Voice Mode Redesign** (VoiceModeView.swift)

### Phase 3: Bug Fixes (Priority: Medium)
8. **LocalModelService Qwen Fix** (LocalModelService.swift)
9. **Chat Performance** (OpenRouterService.swift + ChatView.swift)

### Phase 4: Final
10. **Build, Test, Push to "Qwen-7maj" branch**

---

## 5. Risks
- **News Pre-generation**: May increase app launch time if not done asynchronously. Mitigation: Use `Task.detached` with low priority.
- **Fullscreen Article**: Navigation state management may be tricky. Mitigation: Use `NavigationLink` with proper state.
- **Keyboard Fixes**: iOS keyboard handling is notoriously tricky. Mitigation: Test on multiple device sizes.
- **Qwen Fix**: May require model file verification. Mitigation: Add file existence check before loading.

---

## 6. Test/Build Steps
1. Build the project: `xcodebuild -project ikarus.xcodeproj -scheme Ikarus -destination 'platform=iOS Simulator,name=iPhone 16' build`
2. Test news pre-generation by launching app and immediately opening Discovery
3. Test fullscreen article view by tapping an article
4. Test chat thinking steps by sending a message
5. Test keyboard handling in Code and Media views
6. Test Settings view changes
7. Test Voice Mode redesign
8. Verify clean build with no warnings

---

## 7. Recommended Next Mode
**Code mode** - The plan is complete and implementation can begin. Start with Phase 1 (Core Fixes) and work through each phase sequentially.
