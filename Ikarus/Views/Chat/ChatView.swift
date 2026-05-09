import SwiftUI

// MARK: - Sheet-stacking prevention: ett enum hanterar alla sheets

private enum ActiveSheet: Identifiable {
    case modelSelector
    case discover
    case voiceMode
    case chatParams

    var id: Int { hashValue }
}

struct ChatView: View {
    @ObservedObject private var openRouterService = OpenRouterService.shared
    @ObservedObject private var storageService = StorageService.shared
    @ObservedObject private var costTracker = CostTrackerService.shared

    @State private var messages: [Message]
    @State private var currentThread: ConversationThread?
    @State private var currentCodeThread: ConversationThread?
    // Bug 3: guard mot tom allModels med safe fallback
    @State private var selectedModel: AIModel = AIModel.safestDefaultModel
    @State private var activeSheet: ActiveSheet?
    @State private var inputText = ""
    @State private var pendingAttachments: [Message.Attachment] = []
    @State private var isGenerating = false
    @State private var lastUsage: OpenRouterUsage?
    @State private var orbAppeared = false
    @State private var selectedMode: ChatSurfaceMode = .chat
    @State private var navigationScreen: ChatNavigationScreen = .chat
    @State private var isNavigating = false   // Bug 5: guard mot overlapping nav-animationer
    @State private var lastStreamScroll = Date.distantPast
    @State private var lastCompressedMessageCount: Int = 0
    @State private var latestUserMessageId: String = ""
    @State private var isCompressing = false
    @State private var thinkingLabelsSuperseded = false
    @State private var errorBanner: String?          // Kodkvalitet: synlig error-banner med auto-dismiss
    @State private var attachmentError: String?      // Optimering 8: attachment validation feedback
    @FocusState private var inputFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    // Optimering 8: maxgränser för attachments
    private static let maxAttachmentCount = 10
    private static let maxAttachmentFileNameLength = 500  // proxy för "för stor" vid namn-validering

    var body: some View {
        Group {
            switch navigationScreen {
            case .chat:
                chatSurface
            case .threads:
                ThreadListView(
                    onBack: { navigateTo(.chat) },
                    onSettings: { navigateTo(.settings) },
                    onNewThread: {
                        if selectedMode == .code {
                            currentCodeThread = nil
                        } else {
                            if !messages.isEmpty && currentThread != nil && !storageService.settings.incognitoMode {
                                persistCurrentChatThread(userInput: "")
                            }
                            currentThread = nil
                            messages = []
                        }
                        navigateTo(.chat)
                    },
                    onSelectThread: { thread in
                        // Bug 1: konsekvens vid thread-loading — mode sätts alltid explicit
                        if thread.isCodeThread {
                            currentCodeThread = thread
                            selectedMode = .code
                        } else {
                            currentThread = thread
                            messages = thread.messages
                            selectedMode = .chat
                        }
                        navigateTo(.chat)
                    },
                    showsCodeThreads: selectedMode == .code
                )
                .transition(.move(edge: .leading).combined(with: .opacity))
            case .settings:
                SettingsView(onBack: { navigateTo(.chat) })
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        // Bug 4: ett enda .sheet(item:) ersätter fyra parallella sheets
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
        }
        .overlay(alignment: .top) {
            if let banner = errorBanner {
                ErrorBannerView(message: banner) {
                    errorBanner = nil
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(100)
                .padding(.top, 8)
            }
        }
        .onAppear {
            selectedModel = AIModel.model(by: storageService.settings.selectedModelId) ?? AIModel.safestDefaultModel
            withAnimation(.easeOut(duration: 0.6)) {
                orbAppeared = true
            }
        }
        .onChange(of: selectedModel) { _, model in
            storageService.updateSetting(\.selectedModelId, value: model.id)
        }
        .onChange(of: navigationScreen) { _, screen in
            if screen != .chat {
                Task { await compressIfNeeded() }
            }
        }
        .onChange(of: selectedMode) { _, _ in
            hideKeyboard()
        }
    }

    // MARK: - Thread-safe navigering (Bug 5)

    private func navigateTo(_ screen: ChatNavigationScreen) {
        guard !isNavigating else { return }
        isNavigating = true
        withAnimation(.easeOut(duration: 0.22)) {
            navigationScreen = screen
        }
        // Låt animationen avslutas innan nästa navigering tillåts
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 230_000_000)
            isNavigating = false
        }
    }

    // MARK: - Sheet builder (Bug 4: centraliserad sheet-hantering)

    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet) -> some View {
        switch sheet {
        case .modelSelector:
            ModelSelectorSheet(selectedModel: $selectedModel, availableModels: AIModel.allModels)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        case .discover:
            DiscoverView()
        case .voiceMode:
            // Bug 2: onDismiss garanterar att flaggan alltid återställs
            VoiceModeView(isActive: Binding(
                get: { activeSheet == .voiceMode },
                set: { active in if !active { activeSheet = nil } }
            ))
        case .chatParams:
            ChatParameterSheet(model: selectedModel)
                .presentationDetents([.height(360)])
                .presentationDragIndicator(.visible)
        }
    }

    private var chatSurface: some View {
        ZStack(alignment: .bottom) {
            bg.ignoresSafeArea(.container)

            VStack(spacing: 0) {
                header

                if selectedMode == .code {
                    CodeView(existingThread: currentCodeThread)
                        .id(currentCodeThread?.id ?? "new-code-thread")
                        .ignoresSafeArea(.keyboard, edges: .bottom)
                } else if selectedMode == .media {
                    MediaView()
                } else {
                    ZStack(alignment: .bottom) {
                        if messages.isEmpty {
                            VStack(spacing: 0) {
                                emptyState
                                if !inputFocused && inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    promptChips
                                        .padding(.bottom, 8)
                                }
                            }
                        } else {
                            messagesList
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        hideKeyboard()
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 8).onChanged { value in
                            if abs(value.translation.height) > 6 {
                                hideKeyboard()
                            }
                        }
                    )
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        ChatInputBar(
                            text: $inputText,
                            selectedModel: $selectedModel,
                            attachments: $pendingAttachments,
                            isGenerating: isGenerating,
                            showModelSelector: Binding(
                                get: { activeSheet == .modelSelector },
                                set: { show in activeSheet = show ? .modelSelector : nil }
                            ),
                            showVoiceMode: Binding(
                                get: { activeSheet == .voiceMode },
                                set: { show in activeSheet = show ? .voiceMode : nil }
                            ),
                            onParams: { activeSheet = .chatParams },
                            focus: $inputFocused,
                            onSend: sendMessage
                        )
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .padding(.bottom, inputFocused ? 6 : 10)
                    }
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            // Accessibility 11: accessibilityLabel på "S"-knappen + tooltip
            Button(action: { navigateTo(.threads) }) {
                Text("S")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .ikarusCircleButton()
            }
            .accessibilityLabel("Samtalshistorik")
            .accessibilityHint("Visa alla sparade konversationer och inställningar")

            Spacer()

            VStack(spacing: 3) {
                HStack(spacing: 4) {
                    modeButton(.chat, icon: "sparkles", label: "Chatt")
                    modeButton(.code, icon: "rectangle.connected.to.line.below", label: "Kod")
                    modeButton(.media, icon: "photo.on.rectangle.angled", label: "Media")
                }
                .padding(4)
                .background(Color(hex: "F0F0F0"))
                .clipShape(Capsule())

                if storageService.settings.incognitoMode {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9, weight: .semibold))
                        Text("Inkognito")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(Color(hex: "5E5CE6"))
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
                    .accessibilityLabel("Inkognitoläge aktivt — konversationen sparas inte")
                }
            }

            Spacer()

            // Accessibility 13: label på discover-knappen
            Button(action: { activeSheet = .discover }) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "DDE9E9"), Color(hex: "203F42")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "newspaper")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 34, height: 34)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.10), radius: 3, x: 0, y: 1)
            }
            .accessibilityLabel("Discover")
            .accessibilityHint("Utforska nyheter och innehåll")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    // Accessibility 12: isSelected trait på aktiv mode-knapp
    private func modeButton(_ mode: ChatSurfaceMode, icon: String, label: String) -> some View {
        let isActive = selectedMode == mode
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectedMode = mode
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isActive ? teal : textMuted)
                .frame(width: 48, height: 30)
                .background(
                    Capsule()
                        .fill(isActive ? Color.white : Color.clear)
                        .shadow(color: isActive ? .black.opacity(0.08) : .clear, radius: 5, x: 0, y: 2)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isActive ? [.isSelected] : [])
        .accessibilityHint(isActive ? "Aktivt läge" : "Byt till \(label.lowercased())-läge")
    }

    // MARK: - Empty State (IkarusOrb)

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()

            IkarusProTitle()
                .opacity(orbAppeared ? 1 : 0)
                .scaleEffect(orbAppeared ? 1 : 0.96)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 200)
    }

    // MARK: - Prompt Chips (snabbförslag)

    /// Rotating prompt chip groups with context-aware variations.
    /// Core sets rotate by hour; coding-focused when messages suggest code context.
    private static let promptChipSets: [[String]] = [
        [
            "Vad är SwiftUI?",
            "Förklara skillnaden mellan struct och class",
            "Skriv en enkel HTTP-förfrågan i Swift"
        ],
        [
            "Hur fungerar async/await i Swift?",
            "Förklara @StateObject vs @ObservedObject",
            "Vad är skillnaden mellan value types och reference types?"
        ],
        [
            "Hur optimerar jag en SwiftUI-vy?",
            "Förklara Combine-ramverket med ett exempel",
            "Vad är Actor i Swift Concurrency?"
        ],
        [
            "Hur hanterar jag fel i Swift?",
            "Skriv ett enkelt Unit-test i Swift",
            "Förklara dependency injection med ett iOS-exempel"
        ],
        [
            "Vad är skillnaden mellan map, flatMap och compactMap?",
            "Hur fungerar generics i Swift?",
            "Förklara property wrappers med ett praktiskt exempel"
        ]
    ]

    /// Context-aware prompt chips — varies based on messages and conversation history
    private var activePromptChips: [String] {
        // Base: rotate by hour for natural variation
        let hour = Calendar.current.component(.hour, from: Date())
        let baseIndex = hour % Self.promptChipSets.count
        var chips = Self.promptChipSets[baseIndex]

        // Context-aware: if conversation has code content, suggest code-related chips
        if messages.contains(where: { msg in msg.content.lowercased().contains("swift") || msg.content.lowercased().contains("struct") || msg.content.lowercased().contains("func") }) {
            chips = [
                "Refaktorera denna kod för klarhet",
                "Förklara denna Swift-feature",
                "Skriv ett test för denna funktion"
            ]
        }

        return chips
    }

    private var promptChips: some View {
        VStack(spacing: 10) {
            ForEach(activePromptChips, id: \.self) { text in
                promptChip(text)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func promptChip(_ text: String) -> some View {
        Button {
            inputText = text
            inputFocused = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12))
                    .foregroundColor(teal)
                Text(text)
                    .font(.system(size: 14))
                    .foregroundColor(textPrimary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Snabbfråga: \(text)")
    }

    // MARK: - Messages List

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .id(message.id)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .simultaneousGesture(
                TapGesture().onEnded {
                    hideKeyboard()
                }
            )
            .onChange(of: messages.count) { _, _ in
                if let lastId = messages.last?.id {
                    withAnimation(.easeOut(duration: 0.3)) {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
            .onChange(of: messages.last?.content.count ?? 0) { _, _ in
                guard let lastMessage = messages.last, lastMessage.isStreaming else { return }
                let now = Date()
                // Optimering 7: throttle sänkt från 250ms till 100ms för smidigare streaming
                guard now.timeIntervalSince(lastStreamScroll) > 0.10 else { return }
                lastStreamScroll = now
                withTransaction(Transaction(animation: nil)) {
                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Send

    private func sendMessage() {
        guard !isGenerating else { return }
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty || !pendingAttachments.isEmpty else { return }
        guard selectedModel.id != "fallback" else {
            showErrorBanner("Ingen modell tillgänglig. Kontrollera modelllistan i inställningarna.")
            return
        }

        // Optimering 8: validera antal attachments
        if pendingAttachments.count > Self.maxAttachmentCount {
            showErrorBanner("Max \(Self.maxAttachmentCount) bilagor per meddelande.")
            return
        }

        let outgoingAttachments = pendingAttachments
        let userMessage = Message(role: .user, content: inputText, attachments: outgoingAttachments.isEmpty ? nil : outgoingAttachments)
        messages.append(userMessage)
        latestUserMessageId = userMessage.id
        let userInput = inputText
        inputText = ""
        pendingAttachments = []
        isGenerating = true
        thinkingLabelsSuperseded = false
        hideKeyboard()

        let model = selectedModel
        // Capture latestUserMessageId BEFORE launching the detached task to avoid a race
        // where the value could be updated by a concurrent sendMessage call.
        let capturedLatestUserMessageId = latestUserMessageId

        // Show thought 1 immediately via quick sync labels
        let quickLabels = PromptIntelligence.quickThinkingLabels(for: userInput)
        let assistantMessage = Message(
            role: .assistant,
            content: "",
            thinkingSteps: chatThinkingSteps(quickLabels, activeIndex: 0),
            isStreaming: true,
            modelUsed: model.id
        )
        let assistantMessageId = assistantMessage.id
        messages.append(assistantMessage)

        let settingsSnapshot = storageService.settings
        if !settingsSnapshot.incognitoMode {
            persistCurrentChatThread(userInput: userInput)
        }

        // Animate quick labels immediately (thoughts 1→2→3 while parallel tasks run)
        Task { @MainActor in
            await playThinkingLabels(quickLabels, assistantMessageId: assistantMessageId)
        }

        let customInstructions = settingsSnapshot.customInstructions.trimmingCharacters(in: .whitespacesAndNewlines)
        let systemPrompt = SystemPrompts.chat(
            customInstructions: chatPreferencePrompt(customInstructions, userInput: userInput),
            profession: settingsSnapshot.profession
        )
        let useThinking = settingsSnapshot.isThinkingEnabled(for: model)
        let tokenBudget = responseTokenBudget
        let incognitoMode = settingsSnapshot.incognitoMode
        let memoryEnabled = settingsSnapshot.memoryEnabled

        Task.detached(priority: .userInitiated) {
            let contextString = await MainActor.run {
                memoryEnabled ? MemorySystem.shared.contextString() : ""
            }

            async let realLabelsTask = PromptIntelligence.thinkingLabels(for: userInput)
            async let enhancedPromptTask = PromptIntelligence.enhancePrompt(userInput, context: contextString)

            let (realLabels, enhancedPrompt) = await (realLabelsTask, enhancedPromptTask)

            await MainActor.run {
                let msg = self.messages.first(where: { $0.id == assistantMessageId })
                if msg?.content.isEmpty == true && msg?.isStreaming == true {
                    self.thinkingLabelsSuperseded = true
                    self.updateAssistantMessage(id: assistantMessageId) { m in
                        m.thinkingSteps = self.chatThinkingSteps(realLabels, activeIndex: 2)
                    }
                }
            }

            let modelInput = Self.promptWithAttachmentContext(enhancedPrompt, attachments: outgoingAttachments)
            let remoteMessages = await MainActor.run {
                [OpenRouterMessage(role: "system", content: systemPrompt)]
                + self.compactChatHistory(
                    excludingAssistantId: assistantMessageId,
                    latestUserMessageId: capturedLatestUserMessageId,
                    latestModelInput: modelInput
                )
            }
            let localPrompt = await MainActor.run {
                self.localChatPrompt(systemPrompt: systemPrompt, userInput: modelInput)
            }

            do {
                var capturedUsage: OpenRouterUsage?
                if model.isLocal {
                    let shouldShowLocalStart = await MainActor.run {
                        !LocalModelService.shared.isModelLoaded || LocalModelService.shared.loadedModelId != model.id
                    }
                    if shouldShowLocalStart {
                        await self.updateAssistantMessage(id: assistantMessageId) { message in
                            message.content = "Startar \(model.name) lokalt..."
                            message.isStreaming = true
                        }
                    }
                    let localResponse = await LocalModelService.shared.streamResponseWithThinking(
                        prompt: localPrompt,
                        modelId: model.id,
                        maxTokens: tokenBudget,
                        onUpdate: { @MainActor partial in
                            self.updateAssistantMessage(id: assistantMessageId) { message in
                                message.content = partial.content
                                message.isStreaming = true
                            }
                        }
                    )
                    await self.updateAssistantMessage(id: assistantMessageId) { message in
                        message.content = localResponse.content
                        message.thinkingSteps = nil
                        message.isStreaming = false
                    }
                } else {
                    var streamedContent = ""
                    try await OpenRouterService.shared.streamChatCompletion(
                        messages: remoteMessages,
                        model: model.openRouterSlug,
                        temperature: 0.7,
                        maxTokens: tokenBudget,
                        thinking: useThinking,
                        onChunk: { @MainActor chunk in
                            streamedContent += chunk
                            self.updateAssistantMessage(id: assistantMessageId) { message in
                                message.content = streamedContent
                                message.isStreaming = true
                            }
                        },
                        onThinkingChunk: { @MainActor _ in
                            // Keep clean local thoughts — model's native reasoning doesn't replace them
                        },
                        onComplete: { @MainActor usage in capturedUsage = usage }
                    )
                    let streamedContentSnapshot = streamedContent
                    let finalContent = await MainActor.run {
                        self.messages.first(where: { $0.id == assistantMessageId })?.content ?? streamedContentSnapshot
                    }
                    let parsed = LocalResponseSanitizer.parse(finalContent)
                    await self.updateAssistantMessage(id: assistantMessageId) { message in
                        message.content = parsed.content
                    }
                }

                await self.updateAssistantMessage(id: assistantMessageId) { message in
                    message.thinkingSteps = nil
                    message.isStreaming = false
                    message.timestamp = Date()
                }

                if let usage = capturedUsage {
                    let responseCost = await OpenRouterService.shared.calculateCost(usage: usage, model: model)
                    await MainActor.run {
                        self.costTracker.addCost(model: model, inputTokens: usage.promptTokens, outputTokens: usage.completionTokens)
                    }
                    await self.updateAssistantMessage(id: assistantMessageId) { message in
                        message.responseCost = responseCost
                    }
                }

                // Kodkvalitet 15: ett enda persist-anrop efter svar är klart
                await MainActor.run {
                    if !incognitoMode {
                        self.persistCurrentChatThread(userInput: userInput)
                    }
                }

                let assistantContent = await MainActor.run {
                    self.messages.first(where: { $0.id == assistantMessageId })?.content
                }
                if let assistantContent {
                    Task {
                        await MemorySystem.shared.autoExtract(from: assistantContent, userMessage: userInput)
                    }
                }

                await self.maybeCompressConversation()

            } catch {
                await MainActor.run {
                    let errorText = "Jag kunde inte slutföra svaret just nu.\n\n`\(error.localizedDescription)`"
                    if let index = self.messages.firstIndex(where: { $0.id == assistantMessageId }) {
                        self.messages[index].content = errorText
                        self.messages[index].thinkingSteps = nil
                        self.messages[index].isStreaming = false
                        self.messages[index].timestamp = Date()
                    } else {
                        self.messages.append(Message(role: .assistant, content: errorText))
                    }
                    // Kodkvalitet 16: visa error-banner i 6 sekunder
                    self.showErrorBanner("Anslutningsfel: \(error.localizedDescription)")
                    if !incognitoMode {
                        self.persistCurrentChatThread(userInput: userInput)
                    }
                }
            }

            await MainActor.run {
                self.isGenerating = false
            }
        }
    }

    // MARK: - Error banner helper (kodkvalitet 16: 6s auto-dismiss)

    @MainActor
    private func showErrorBanner(_ message: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            errorBanner = message
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            withAnimation(.easeOut(duration: 0.3)) {
                // Stäng bara om det är samma meddelande (inte ett nyare fel)
                if errorBanner == message {
                    errorBanner = nil
                }
            }
        }
    }

    @MainActor
    private func updateAssistantMessage(id: String, update: (inout Message) -> Void) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        update(&messages[index])
    }

    // Optimering 10: dynamisk timing för thinking-labels baserat på hur snabbt prompt-enhancing körs
    @MainActor
    private func playThinkingLabels(_ labels: [String], assistantMessageId: String) async {
        let visibleLabels = Array(labels.prefix(3))
        // Första label visas direkt, sedan adaptiv paus
        for index in visibleLabels.indices {
            guard !thinkingLabelsSuperseded else { return }
            guard let message = messages.first(where: { $0.id == assistantMessageId }),
                  message.isStreaming && message.content.isEmpty else { return }
            updateAssistantMessage(id: assistantMessageId) { message in
                message.thinkingSteps = chatThinkingSteps(visibleLabels, activeIndex: index)
            }
            // Första steget direkt, resterande med kortare 300ms paus (tidigare 400ms)
            if index < visibleLabels.count - 1 {
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
        }
    }

    private func chatThinkingSteps(_ labels: [String], activeIndex: Int) -> [Message.ThinkingStep] {
        let visibleLabels = Array(labels.prefix(3))
        return visibleLabels.enumerated().map { index, label in
            Message.ThinkingStep(
                title: label,
                isComplete: index < activeIndex,
                isAnimating: index == activeIndex
            )
        }
    }

    // MARK: - Memory Compression

    private func maybeCompressConversation() async {
        let count = await MainActor.run { messages.count }
        guard count > 0 && count % 6 == 0 else { return }
        let alreadyCompressing = await MainActor.run { isCompressing }
        guard !alreadyCompressing else { return }
        await compressConversation()
    }

    private func compressIfNeeded() async {
        let count = await MainActor.run { messages.count }
        let lastCompressed = await MainActor.run { lastCompressedMessageCount }
        guard count >= 3 && lastCompressed < count else { return }
        let alreadyCompressing = await MainActor.run { isCompressing }
        guard !alreadyCompressing else { return }
        await compressConversation()
    }

    private func compressConversation() async {
        guard OpenRouterService.shared.isConfigured else { return }
        await MainActor.run { isCompressing = true }
        defer { Task { await MainActor.run { self.isCompressing = false } } }

        let (conversationText, compressionSlug) = await MainActor.run {
            let text = messages.suffix(10)
                .filter { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .map { "\($0.role == .user ? "Användare" : "Ikarus"): \(String($0.content.prefix(600)))" }
                .joined(separator: "\n\n")
            // Use the user's selected model for compression if it's a cloud model;
            // otherwise pick the first available cloud model to avoid sending to a local endpoint.
            let slug = selectedModel.isLocal
                ? (AIModel.allModels.first(where: { !$0.isLocal })?.openRouterSlug ?? selectedModel.openRouterSlug)
                : selectedModel.openRouterSlug
            return (text, slug)
        }
        guard !conversationText.isEmpty, !compressionSlug.isEmpty else { return }

        let prompt = """
        Analysera denna konversation och returnera JSON:
        {"memories":[{"memory":"...","category":"Faktum","confidence":0.85}],"context":"..."}

        Regler:
        - memories: Viktiga långsiktiga fakta om användaren (max 5). Spara aldrig temp-info.
        - context: Komprimerad konversationskontext, max 5500 tecken.
        - Tillåtna kategorier: Faktum, Preferens, Projekt, Vana, Åsikt, Övrigt

        Konversation:
        \(conversationText)
        """

        do {
            let response = try await OpenRouterService.shared.chatCompletion(
                messages: [
                    OpenRouterMessage(role: "system", content: "Du komprimerar konversationshistorik till minnen och kontext. Returnera bara JSON."),
                    OpenRouterMessage(role: "user", content: prompt)
                ],
                model: compressionSlug,
                temperature: 0.1,
                maxTokens: 1200
            )
            let raw = response.choices.first?.message.content ?? ""
            await parseAndStoreCompression(raw)
        } catch {}

        await MainActor.run {
            lastCompressedMessageCount = messages.count
        }
    }

    private func parseAndStoreCompression(_ raw: String) async {
        guard let start = raw.firstIndex(of: "{"),
              let end = raw.lastIndex(of: "}") else { return }
        let json = String(raw[start...end])
        guard let data = json.data(using: .utf8) else { return }

        struct CompressionResult: Codable {
            let memories: [MemoryCandidate]?
            let context: String?
        }

        guard let result = try? JSONDecoder().decode(CompressionResult.self, from: data) else { return }

        await MainActor.run {
            if let candidates = result.memories {
                for candidate in candidates where candidate.confidence >= 0.6 {
                    let category = MemoryCategory(rawValue: candidate.category) ?? .other
                    let mem = AppMemory(content: candidate.memory, category: category, source: .auto, confidence: candidate.confidence)
                    MemorySystem.shared.add(mem)
                }
            }
            if let context = result.context, !context.isEmpty {
                storageService.settings.savedContext = StorageService.clampedContext(context)
                storageService.saveSettings()
            }
        }
    }

    private func threadTitle(from userInput: String) -> String {
        guard userInput.count > 48 else { return userInput }
        let truncated = String(userInput.prefix(48))
        if let lastSpace = truncated.lastIndex(of: " ") {
            return String(truncated[..<lastSpace]) + "..."
        }
        return truncated + "..."
    }

    private func persistCurrentChatThread(userInput: String) {
        if currentThread == nil {
            let thread = ConversationThread(title: threadTitle(from: userInput), preview: userInput, messages: messages)
            currentThread = thread
            storageService.addThread(thread)
        } else {
            guard var thread = currentThread else { return }
            thread.messages = messages
            thread.preview = messages.last(where: { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?.content ?? userInput
            thread.timestamp = Date()
            currentThread = thread
            storageService.updateThread(thread)
        }
    }

    nonisolated private static func promptWithAttachmentContext(_ prompt: String, attachments: [Message.Attachment]) -> String {
        guard !attachments.isEmpty else { return prompt }
        let names = attachments.map { "- \($0.fileName) (\($0.fileType.rawValue))" }.joined(separator: "\n")
        return "\(prompt)\n\nBilagor:\n\(names)"
    }

    // Optimering 6: suffix(6) -> suffix(10) för bättre samtalskontext
    private func compactChatHistory(excludingAssistantId: String, latestUserMessageId: String, latestModelInput: String? = nil) -> [OpenRouterMessage] {
        messages
            .filter { $0.id != excludingAssistantId }
            .filter { $0.role == .user || $0.role == .assistant }
            .filter { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .suffix(10)
            .map { message in
                let content: String
                if message.role == .user && message.id == latestUserMessageId {
                    content = latestModelInput ?? Self.promptWithAttachmentContext(message.content, attachments: message.attachments ?? [])
                } else {
                    content = compactHistoryContent(message.content, limit: message.role == .assistant ? 1_600 : 1_200)
                }
                return OpenRouterMessage(role: message.role.rawValue, content: content)
            }
    }

    private func compactHistoryContent(_ content: String, limit: Int) -> String {
        let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count > limit else { return cleaned }
        return String(cleaned.prefix(limit)) + "\n\n[tidigare svar trunkerat för snabbare streaming]"
    }

    private func chatPreferencePrompt(_ customInstructions: String, userInput: String) -> String? {
        var parts: [String] = []
        if !customInstructions.isEmpty {
            parts.append(customInstructions)
        }
        let settings = storageService.settings
        if settings.memoryEnabled {
            let memoryContext = settings.memorySearchEnabled
                ? MemorySystem.shared.relevantContext(for: userInput, limit: 8)
                : MemorySystem.shared.contextString()
            if !memoryContext.isEmpty {
                parts.append(memoryContext)
            }
        }
        parts.append("Svarsformat: \(settings.answerFormat.promptLabel).")
        parts.append("Svarslängd: \(settings.answerLength.promptLabel).")
        if settings.language == "en" {
            parts.append("Använd engelska som standardspråk.")
        } else if settings.language == "sv" {
            parts.append("Använd svenska som standardspråk.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }

    private var responseTokenBudget: Int {
        switch storageService.settings.answerLength {
        case .short: return 550
        case .medium: return 900
        case .long: return 1500
        }
    }

    private func localChatPrompt(systemPrompt: String, userInput: String) -> String {
        var history = messages
            .filter { $0.role == .user || $0.role == .assistant }
            .filter { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if history.last?.role == .user {
            history.removeLast()
        }

        let recentContext = history
            .suffix(8)
            .map { "\($0.role == .user ? "Användare" : "Ikarus"): \($0.content)" }
            .joined(separator: "\n\n")

        return """
        \(systemPrompt)

        Senaste konversation:
        \(recentContext)

        Svara på användarens senaste meddelande:
        \(userInput)
        """
    }

    private func hideKeyboard() {
        inputFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Shared view modifier (kodkvalitet 22)

private extension View {
    /// Cirkelformatad header-knapp (delad stil för "S" och liknande knappar)
    func ikarusCircleButton() -> some View {
        self
            .frame(width: 34, height: 34)
            .background(Color(hex: "F2F1EE"))
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 0.5))
    }
}

// MARK: - Error Banner (kodkvalitet 16: tydlig, dismissbar banner med 6s auto-dismiss)

private struct ErrorBannerView: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.white)
                .font(.system(size: 15, weight: .semibold))
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
            }
            .accessibilityLabel("Stäng felmeddelande")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: "D9534F"))
                .shadow(color: .black.opacity(0.18), radius: 8, x: 0, y: 3)
        )
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Fel: \(message)")
    }
}

// MARK: - AIModel safe default (Bug 3)

private extension AIModel {
    /// Säker fallback om allModels av någon anledning är tom
    static var safestDefaultModel: AIModel {
        AIModel.allModels.first { $0.id == "grok-4.1-fast" }
            ?? AIModel.allModels.first
            ?? AIModel(
                id: "fallback",
                name: "Standardmodell",
                openRouterSlug: "",
                subtitle: "Fallback",
                inputPricePerMillion: 0,
                outputPricePerMillion: 0,
                iconName: "brain",
                supportsThinking: false,
                isPro: false,
                isMax: false,
                isLocal: false
            )
    }
}

private enum ChatSurfaceMode {
    case chat
    case code
    case media
}

private enum ChatNavigationScreen {
    case chat
    case threads
    case settings
}

private struct ChatParameterSheet: View {
    @ObservedObject private var storage = StorageService.shared
    let model: AIModel

    private let teal = Color(hex: "2A7A7F")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Parametrar")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Spacer()
                    // Kodkvalitet 17: ellipsis om modellnamn är långt
                    Text(model.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(teal)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 140, alignment: .trailing)
                }

                VStack(spacing: 0) {
                    settingRow(
                        title: "Tänkande",
                        subtitle: model.supportsThinking ? "Av som standard. Slå på bara när du vill betala för djupare resonemang." : "Vald modell stödjer inte reasoning via OpenRouter.",
                        icon: "brain.head.profile"
                    ) {
                        Toggle("", isOn: Binding(
                            get: { storage.settings.isThinkingEnabled(for: model) },
                            set: { storage.setThinkingEnabled($0, for: model) }
                        ))
                        .labelsHidden()
                        .tint(teal)
                        .disabled(!model.supportsThinking)
                    }

                    Divider().padding(.leading, 54)

                    settingRow(title: "Svarslängd", subtitle: "Styr max tokens och hur snabbt svaret brukar starta.", icon: "text.line.first.and.arrowtriangle.forward") {
                        Picker("", selection: Binding(
                            get: { storage.settings.answerLength },
                            set: { storage.updateSetting(\.answerLength, value: $0) }
                        )) {
                            Text("Kort").tag(AppSettings.AnswerLength.short)
                            Text("Lagom").tag(AppSettings.AnswerLength.medium)
                            Text("Långt").tag(AppSettings.AnswerLength.long)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 176)
                    }

                    Divider().padding(.leading, 54)

                    settingRow(title: "Format", subtitle: "Premium markdown med rubriker, listor, tabeller och kodblock.", icon: "text.alignleft") {
                        Picker("", selection: Binding(
                            get: { storage.settings.answerFormat },
                            set: { storage.updateSetting(\.answerFormat, value: $0) }
                        )) {
                            Text("Kort").tag(AppSettings.AnswerFormat.concise)
                            Text("Detalj").tag(AppSettings.AnswerFormat.detailed)
                            Text("Struktur").tag(AppSettings.AnswerFormat.structured)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 190)
                    }
                }
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text("Tips: Låt tänkande vara av för snabb vardagschatt. Slå på det för svåra kodproblem, djup analys och planering.")
                    .font(.system(size: 12))
                    .foregroundColor(textFaint)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()
            }
            .padding(20)
        }
    }

    private func settingRow<Accessory: View>(title: String, subtitle: String, icon: String, @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(teal)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(textPrimary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(textMuted)
                    .lineLimit(2)
            }
            Spacer(minLength: 10)
            accessory()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
    }
}

private struct IkarusProTitle: View {
    @State private var shimmer = false

    var body: some View {
        HStack(spacing: 6) {
            Text("Ikarus")
                .foregroundColor(Color(hex: "1E1E1E"))
                .overlay(glossMask)
            Text("Pro")
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.black.opacity(0.42), Color(hex: "2A7A7F").opacity(0.72), Color.black.opacity(0.35)],
                        startPoint: shimmer ? .trailing : .leading,
                        endPoint: shimmer ? .leading : .trailing
                    )
                )
        }
        .font(.system(size: 30, weight: .regular))
        .onAppear {
            withAnimation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
        .onDisappear {
            shimmer = false
        }
    }

    private var glossMask: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.55), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: proxy.size.width * 0.35)
                .offset(x: shimmer ? proxy.size.width * 1.15 : -proxy.size.width * 0.45)
                .blendMode(.screen)
        }
        .mask(Text("Ikarus").font(.system(size: 30, weight: .regular)))
        .allowsHitTesting(false)
    }
}

// MARK: - Init

extension ChatView {
    init(previewMessages: [Message] = []) {
        _messages = State(initialValue: previewMessages)
        _currentThread = State(initialValue: nil)
        _currentCodeThread = State(initialValue: nil)
    }

    init(existingThread: ConversationThread) {
        _messages = State(initialValue: existingThread.isCodeThread ? [] : existingThread.messages)
        _currentThread = State(initialValue: existingThread.isCodeThread ? nil : existingThread)
        _currentCodeThread = State(initialValue: existingThread.isCodeThread ? existingThread : nil)
        // Bug 1: selectedMode sätts konsekvent baserat på isCodeThread
        _selectedMode = State(initialValue: existingThread.isCodeThread ? .code : .chat)
    }
}

// MARK: - Preview

#Preview("Tomt läge") {
    ChatView()
}

#Preview("Med meddelanden") {
    ChatView(previewMessages: [
        Message(role: .user, content: "Vad är skillnaden mellan en struct och en klass i Swift?"),
        Message(role: .assistant, content: "**Struct** är en värdetyp (value type) medan **class** är en referenstyp (reference type).\n\n- Structs kopieras när de tilldelas, classes delar referens.\n- Structs har automatisk memberwise init, classes kräver egen init.\n- Båda kan ha properties och methods, men classes stödjer arv.\n\nI SwiftUI används nästan uteslutande structs för views.", modelUsed: "openai/gpt-4o"),
        Message(role: .user, content: "Tack, det var tydligt!"),
        Message(role: .assistant, content: "Varsågod! Har du fler frågor om Swift är det bara att fråga.", modelUsed: "openai/gpt-4o"),
    ])
}
