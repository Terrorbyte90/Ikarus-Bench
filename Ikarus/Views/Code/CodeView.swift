import SwiftUI

// MARK: - CodeView
/// Ikarus Code — AI-assisterad kodutveckling med agent-routing och GitHub-integration.
struct CodeView: View {
    // Shared singletons must use @ObservedObject, not @StateObject.
    // @StateObject is for objects owned by the view; .shared singletons are owned externally.
    // Using @StateObject with .shared can cause crashes when SwiftUI re-evaluates the view.
    @ObservedObject private var storage   = StorageService.shared
    @ObservedObject private var openRouter = OpenRouterService.shared
    @ObservedObject private var costTracker = CostTrackerService.shared
    @ObservedObject private var github = GitHubService.shared
    @ObservedObject private var agentRouter = AgentRouter.shared
    @ObservedObject private var smartRouter = SmartAgentRouter.shared
    @ObservedObject private var contextManager = CodeContextManager.shared
    @ObservedObject private var conversationMemory = ConversationMemory.shared
    @ObservedObject private var conversationIntelligence = ConversationIntelligence.shared
    @ObservedObject private var architectureIntelligence = ArchitectureIntelligence.shared
    @ObservedObject private var adaptivePersonality = AdaptiveAgentPersonality.shared
    @ObservedObject private var promptTemplateService = PromptTemplateService.shared
    @ObservedObject private var errorRecoveryManager = ErrorRecoveryManager.shared
    @ObservedObject private var conversationExporter = ConversationExporter.shared

    @State private var selectedAgent: AgentMode = .auto
    @State private var showConversationInsights = false
    @State private var showExportOptions = false
    @State private var exportFormat: ConversationExporter.ExportFormat = .markdown
    @State private var routedAgent: AgentType?
    @State private var selectedModel: AIModel = AIModel.model(by: "qwen3.6-plus") ?? .defaultModel
    @State private var inputText: String = ""
    @State private var messages: [Message] = []
    @State private var currentThread: ConversationThread?
    @State private var isStreaming: Bool = false
    @State private var showGitHubSetup: Bool = false
    @State private var showModelSelector: Bool = false
    @State private var buildStatus: CodeThread.BuildStatus = .idle
    @State private var showBuildStatus: Bool = false
    @State private var githubError: String?
    @State private var keyboardFrame: CGRect = .zero
    @State private var queuedPrompts: [String] = []
    @State private var lastBuildRefresh: Date = .distantPast
    @State private var isBuildTriggering: Bool = false
    @FocusState private var inputFocused: Bool

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    init(existingThread: ConversationThread? = nil) {
        _messages = State(initialValue: existingThread?.messages ?? [])
        _currentThread = State(initialValue: existingThread)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                bg.ignoresSafeArea(.container)

                VStack(spacing: 0) {
                    navBar

                    // Build status (kollapsar om inaktiv)
                    if showBuildStatus {
                        VStack(alignment: .leading, spacing: 8) {
                            BuildStatusView(buildStatus: buildStatus, expanded: true)
                            if let githubError {
                                Text(githubError)
                                    .font(.system(size: 12))
                                    .foregroundColor(Color(hex: "FF3B30"))
                                    .padding(.horizontal, 12)
                                    .padding(.bottom, 8)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Meddelandeflöde
                    if messages.isEmpty {
                        emptyCodeState
                    } else {
                        messageList
                    }
                }
                .padding(.bottom, codeInputReserveHeight)

                VStack(spacing: 0) {
                    AgentChipBar(selectedAgent: $selectedAgent) { agent in
                        if agent != .auto, let model = AIModel.model(by: agent.defaultModel) {
                            selectedModel = model
                        }
                    }

                    // Smart Prompt Templates when input is focused
                    if inputFocused {
                        let suggested = promptTemplateService.suggestTemplates(
                            for: contextManager.currentContext?.lastChangedFiles.first,
                            agentType: agentType(for: selectedAgent, prompt: "")
                        )
                        if !suggested.isEmpty {
                            SmartPromptTemplates(templates: suggested) { prompt in
                                inputText = prompt
                            }
                        }
                    }

                    inputBar
                }
                .padding(.top, 4)
                .padding(.bottom, codeInputBottomPadding(in: geometry))
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            // Gesture controls: Swipe to change agents
            // Kräver att draget är övervägande horisontellt för att inte störa vertikal scrollning
            .gesture(
                DragGesture()
                    .onEnded { value in
                        let h = abs(value.translation.width)
                        let v = abs(value.translation.height)
                        guard h > v, h > 50 else { return }
                        if value.translation.width > 50 {
                            swipeAgent(direction: .previous)
                        } else if value.translation.width < -50 {
                            swipeAgent(direction: .next)
                        }
                    }
            )
        }
        .sheet(isPresented: $showGitHubSetup) {
            GitHubSetupSheet()
        }
        .onChange(of: showGitHubSetup) { _, isShown in
            if !isShown {
                github.stopMonitoringBuildStatus()
            }
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel, availableModels: AIModel.allModels)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showConversationInsights) {
            NavigationView {
                VStack {
                    ConversationInsightsPanel(
                        conversationIntelligence: conversationIntelligence,
                        adaptivePersonality: adaptivePersonality
                    )
                    .padding()

                    Spacer()
                }
                .navigationTitle("Conversation Insights")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            showConversationInsights = false
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showExportOptions) {
            NavigationView {
                VStack(spacing: 16) {
                    Text("Export Conversation")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(ConversationExporter.ExportFormat.allCases, id: \.self) { format in
                        Button {
                            let content = conversationExporter.getExportContent(
                                messages: messages,
                                format: format,
                                title: "Code Conversation"
                            )
                            UIPasteboard.general.string = content
                            showExportOptions = false
                        } label: {
                            HStack {
                                Image(systemName: "doc.text")
                                    .foregroundColor(teal)
                                Text(format.rawValue)
                                    .foregroundColor(textPrimary)
                                Spacer()
                                Image(systemName: "arrow.right")
                                    .foregroundColor(textMuted)
                            }
                            .padding()
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    Spacer()
                }
                .padding()
                .navigationTitle("Export")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Cancel") {
                            showExportOptions = false
                        }
                    }
                }
            }
        }
        .onAppear {
            selectedModel = AIModel.model(by: storage.settings.codeModelId) ?? AIModel.model(by: "qwen3.6-plus") ?? .defaultModel

            // Initiera CodeContext
            Task { @MainActor in
                contextManager.updateContext(
                    branch: github.selectedBranch ?? "main",
                    commits: [],
                    changedFiles: [],
                    buildStatus: .idle,
                    repoPath: github.currentRepo?.fullName
                )
            }

            refreshBuildStatus()
        }
        .onChange(of: selectedModel) { _, model in
            storage.updateSetting(\.codeModelId, value: model.id)
        }
        .onChange(of: github.currentRepo?.fullName) { _, _ in
            refreshBuildStatus()
        }
        .onChange(of: github.selectedBranch) { _, _ in
            refreshBuildStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            updateKeyboardFrame(notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
            updateKeyboardFrame(notification, forceHidden: true)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: showBuildStatus)
    }

    private var codeInputReserveHeight: CGFloat {
        inputFocused ? 150 : 162
    }

    private func codeInputBottomPadding(in geometry: GeometryProxy) -> CGFloat {
        let base = inputFocused ? CGFloat(6) : CGFloat(10)
        guard keyboardFrame != .zero else { return base }
        let viewFrame = geometry.frame(in: .global)
        let overlap = max(0, viewFrame.maxY - keyboardFrame.minY)
        guard overlap > 0 else { return base }
        return max(base, overlap)
    }

    private func updateKeyboardFrame(_ notification: Notification, forceHidden: Bool = false) {
        let targetFrame: CGRect
        if forceHidden {
            targetFrame = .zero
        } else {
            targetFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect ?? .zero
        }
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        let animation = Animation.timingCurve(0.25, 0.1, 0.25, 1, duration: duration)
        withAnimation(animation) {
            keyboardFrame = targetFrame
        }
    }

    // MARK: - Nav Bar
    private var navBar: some View {
        HStack(spacing: 12) {
            Button { showModelSelector = true } label: {
                HStack(spacing: 7) {
                    ModelIconView(model: selectedModel, size: 24)
                    Text(selectedModel.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Color.white)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 1)
            }
            .buttonStyle(.plain)

            Button {
                showGitHubSetup = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: github.currentRepo == nil ? "plus.circle" : "arrow.branch")
                        .font(.system(size: 12))
                    Text(repoLabel)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundColor(github.currentRepo == nil ? textMuted : teal)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(github.currentRepo == nil ? Color(hex: "E8E7E3") : teal.opacity(0.10))
                )
            }
            .buttonStyle(.plain)

            Button {
                showConversationInsights.toggle()
            } label: {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(teal)
                    .frame(width: 32, height: 32)
                    .background(Color.white)
                    .clipShape(Circle())
            }

            Button {
                showExportOptions.toggle()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(teal)
                    .frame(width: 32, height: 32)
                    .background(Color.white)
                    .clipShape(Circle())
            }

            Button {
                handleBuildStatusTap()
            } label: {
                Image(systemName: buildStatusIcon)
                    .font(.system(size: 17))
                    .foregroundColor(buildStatusColor)
                    .frame(width: 32, height: 32)
                    .background(Color.white)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    // MARK: - Empty State
    private var emptyCodeState: some View {
        VStack(spacing: 22) {
            Spacer()

            CodeProTitle()

            if !inputFocused && inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                VStack(spacing: 8) {
                    codeSuggestion("Öppna senaste branch i GitHub repo")
                    codeSuggestion("Sammanfatta ändringar och föreslå nästa steg")
                    codeSuggestion("Hitta buggar i SwiftUI-vyn")
                }
                .padding(.horizontal, 18)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()
            Spacer().frame(height: 118)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    // MARK: - Message List
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 8) {
                    ForEach(messages) { msg in
                        ConversationalMessage(message: msg)
                            .id(msg.id)
                    }
                    Color.clear.frame(height: 12).id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .simultaneousGesture(
                TapGesture().onEnded {
                    dismissKeyboard()
                }
            )
            .onChange(of: messages.count) { _, _ in
                withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
            }
            // Trigga scroll vid streaming-uppdateringar. Vi jämför content-längd istället för
            // hela strängen för att undvika dyr string-equality vid stora svar.
            .onChange(of: messages.last?.content.count ?? 0) { _, _ in
                withAnimation(.linear(duration: 0.12)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Input Bar
    private var inputBar: some View {
        VStack(spacing: 0) {
            TextField("Lägg till detaljer eller förtydliga...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.top, 13)
                .padding(.bottom, 7)
                .focused($inputFocused)
                .submitLabel(.send)
                .onSubmit {
                    sendMessage()
                }

            HStack(spacing: 7) {
                Button { showGitHubSetup = true } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color(hex: "3A3A3C"))
                        .frame(width: 32, height: 32)
                        .background(Color(hex: "F2F2F2"))
                        .clipShape(Circle())
                }

                HStack(spacing: 5) {
                    Image(systemName: activeAgentIcon)
                        .font(.system(size: 12, weight: .medium))
                    Text(activeAgentLabel)
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(teal)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(teal.opacity(0.10))
                .clipShape(Capsule())

                Spacer()

                if !queuedPrompts.isEmpty {
                    Text("\(queuedPrompts.count) i kö")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(teal)
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(teal.opacity(0.10))
                        .clipShape(Capsule())
                }

                Button { showBuildStatus.toggle() } label: {
                    Image(systemName: buildStatusIcon)
                        .font(.system(size: 15))
                        .foregroundColor(buildStatusColor)
                        .frame(width: 32, height: 32)
                        .background(Color(hex: "F2F2F2"))
                        .clipShape(Circle())
                }

                Button { sendMessage() } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(hex: "BCBCBE") : teal)
                        .clipShape(Circle())
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .background(
            // Theme Improvement: Glassmorphism effect
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.95),
                            Color.white.opacity(0.90)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Color.black.opacity(0.075), radius: 18, x: 0, y: 7)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.6), lineWidth: 0.5)
                )
        )
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, keyboardFrame == .zero ? 8 : 0)
        .simultaneousGesture(
            DragGesture(minimumDistance: 10).onChanged { value in
                if value.translation.height > 8 {
                    dismissKeyboard()
                }
            }
        )
    }

    private func codeSuggestion(_ title: String) -> some View {
        Button {
            inputText = title
            inputFocused = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12))
                    .foregroundColor(teal)
                Text(title)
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
    }

    // MARK: - Actions
    private func sendMessage() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        dismissKeyboard()
        queuedPrompts.append(prompt)
        processNextQueuedPrompt()
    }

    // MARK: - Gesture Controls: Swipe to switch agents
    private func swipeAgent(direction: SwipeDirection) {
        let agents: [AgentMode] = [.auto, .architect, .coder, .debug, .plan, .chat]
        guard let currentIndex = agents.firstIndex(of: selectedAgent) else { return }

        let nextIndex: Int
        switch direction {
        case .previous:
            nextIndex = currentIndex == 0 ? agents.count - 1 : currentIndex - 1
        case .next:
            nextIndex = currentIndex == agents.count - 1 ? 0 : currentIndex + 1
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            selectedAgent = agents[nextIndex]
            if selectedAgent != .auto, let model = AIModel.model(by: selectedAgent.defaultModel) {
                selectedModel = model
            }
        }
    }

    private enum SwipeDirection {
        case previous, next
    }

    private func processNextQueuedPrompt() {
        // Race condition guard: kolla isStreaming FÖRE vi tar från kön
        guard !isStreaming, !queuedPrompts.isEmpty else { return }
        // Sätt isStreaming direkt för att förhindra dubbla anrop om processNextQueuedPrompt
        // anropas igen innan Task börjar köra
        isStreaming = true
        let prompt = queuedPrompts.removeFirst()
        let model = selectedModel
        let agentMode = selectedAgent
        let userMsg = Message(
            id: UUID().uuidString,
            role: .user,
            content: prompt,
            timestamp: Date()
        )
        withAnimation { messages.append(userMsg) }

        Task { @MainActor in
            let agentType = agentType(for: agentMode, prompt: prompt)
            routedAgent = agentType
            agentRouter.setAgent(agentType)
            let aiMsg = Message(
                id: UUID().uuidString,
                role: .assistant,
                content: "",
                timestamp: Date(),
                thinkingSteps: startingAgentSteps(agent: agentType),
                modelUsed: model.id
            )
            let assistantMessageId = aiMsg.id
            messages.append(aiMsg)

            // Lägg till konversation i minnet
            conversationMemory.addMessage(
                id: userMsg.id,
                content: prompt,
                agent: agentType,
                context: contextManager.currentContext?.lastChangedFiles.joined(separator: ", ")
            )

            // Spåra konversation för intelligens
            conversationIntelligence.addMessage(
                id: userMsg.id,
                content: prompt,
                agent: agentType,
                context: nil
            )

            do {
                updateCodeMessage(id: assistantMessageId) { message in
                    message.isStreaming = true
                }
                let codeContext = await buildCodeContext(for: agentType, prompt: prompt)
                updateCodeMessage(id: assistantMessageId) { message in
                    message.thinkingSteps = initialAgentSteps(agent: agentType, context: codeContext)
                    message.isStreaming = true
                }
                if model.isLocal {
                    let result = await LocalModelService.shared.streamResponseWithThinking(
                        prompt: localCodePrompt(agent: agentType, context: codeContext, prompt: prompt),
                        modelId: model.id,
                        maxTokens: 700,
                        onUpdate: { partial in
                            updateCodeMessage(id: assistantMessageId) { message in
                                message.content = partial.content
                                message.thinkingSteps = mergedThinking(existing: message.thinkingSteps, generated: partial.thinkingSteps)
                                message.isStreaming = true
                            }
                        }
                    )
                    updateCodeMessage(id: assistantMessageId) { message in
                        message.content = result.content
                        message.thinkingSteps = mergedThinking(existing: message.thinkingSteps, generated: result.thinkingSteps)
                    }
                } else {
                    var capturedUsage: OpenRouterUsage?
                    let useThinking = storage.settings.isThinkingEnabled(for: model)
                    var requestMessages = [
                        OpenRouterMessage(role: "system", content: codeSystemPrompt(for: agentType, context: codeContext)),
                    ]
                    requestMessages.append(contentsOf: recentCodeMessages(excludingLastAssistant: true, excludingLatestUser: true))
                    requestMessages.append(OpenRouterMessage(role: "user", content: prompt))
                    var streamedThinking = ""
                    var streamedContent = ""
                    try await openRouter.streamChatCompletion(
                        messages: requestMessages,
                        model: model.openRouterSlug,
                        temperature: 0.7,
                        maxTokens: 900,
                        thinking: useThinking,
                        onChunk: { chunk in
                            streamedContent += chunk
                            updateCodeMessage(id: assistantMessageId) { message in
                                message.content = streamedContent
                                message.isStreaming = true
                            }
                        },
                        onThinkingChunk: { chunk in
                            streamedThinking += chunk
                            let steps = LocalResponseSanitizer.thinkingSteps(from: streamedThinking)
                            updateCodeMessage(id: assistantMessageId) { message in
                                message.thinkingSteps = mergedThinking(existing: message.thinkingSteps, generated: steps)
                            }
                        },
                        onComplete: { usage in capturedUsage = usage }
                    )
                    let finalContent = messages.first(where: { $0.id == assistantMessageId })?.content ?? streamedContent
                    let parsed = LocalResponseSanitizer.parse(finalContent)
                    updateCodeMessage(id: assistantMessageId) { message in
                        message.content = parsed.content
                        if !parsed.thinkingSteps.isEmpty {
                            message.thinkingSteps = mergedThinking(existing: message.thinkingSteps, generated: parsed.thinkingSteps)
                        }
                    }
                    if let usage = capturedUsage {
                        costTracker.addCost(model: model, inputTokens: usage.promptTokens, outputTokens: usage.completionTokens)
                        updateCodeMessage(id: assistantMessageId) { message in
                            message.responseCost = openRouter.calculateCost(usage: usage, model: model)
                        }
                    }
                }
                let finalMsg = messages.first(where: { $0.id == assistantMessageId })
                updateCodeMessage(id: assistantMessageId) { message in
                    message.thinkingSteps = completeThinking(message.thinkingSteps)
                    message.isStreaming = false
                    message.timestamp = Date()
                }

                // Spåra assistantsvar i konversationsintelligensen
                if let finalMsg = finalMsg {
                    conversationIntelligence.addMessage(
                        id: assistantMessageId,
                        content: finalMsg.content,
                        agent: agentType,
                        context: nil
                    )
                }

                // Registrera agentprestanda (feedback antas vara "accepted" för framgångsrika svar)
                adaptivePersonality.recordAgentResponse(
                    agent: agentType,
                    responseTime: Date().timeIntervalSince(userMsg.timestamp),
                    feedback: .accepted
                )

                // Återställ retry-räknaren efter ett lyckat svar så nästa konversation startar fräscht.
                errorRecoveryManager.resetRetryCounter()

                saveCurrentCodeThread(userPrompt: prompt)

                isStreaming = false
                processNextQueuedPrompt()
            } catch {
                // Hantera fel med recovery strategy.
                // handleAPIError inkrementerar retryAttempts — spara snapshots av räknaren INNAN
                // vi bestämmer om vi ska visa retry-text och om vi faktiskt ska retry.
                let recovery = errorRecoveryManager.handleAPIError(error, primaryModel: model.openRouterSlug)
                let willRetry = errorRecoveryManager.shouldRetry()

                var errorMessage = "Fel uppstod: \(recovery.error)\n\nÅterhämtningsstrategi:\n"
                for (idx, step) in recovery.recoverySteps.enumerated() {
                    errorMessage += "\(idx + 1). \(step)\n"
                }

                if willRetry {
                    errorMessage += "\nFörsöker igen (försök \(recovery.retryCount)/3)..."
                } else {
                    errorMessage += "\nMax försök nått. Kontrollera inställningarna."
                }

                updateCodeMessage(id: assistantMessageId) { message in
                    message.content = errorMessage
                    message.thinkingSteps = completeThinking(message.thinkingSteps)
                    message.isStreaming = false
                    message.timestamp = Date()
                }

                // Registrera fel som negativ feedback
                adaptivePersonality.recordAgentResponse(
                    agent: agentType,
                    responseTime: Date().timeIntervalSince(userMsg.timestamp),
                    feedback: .rejected
                )

                // isStreaming = false MÅSTE sättas INNAN retry-Tasken startar, annars ser
                // processNextQueuedPrompt() isStreaming == true och returnerar direkt.
                // Vi sätter det här — retry-Tasken behöver alltså INTE sätta det.
                isStreaming = false

                if willRetry {
                    // Automatic retry med exponential backoff.
                    // isStreaming är redan false här, så processNextQueuedPrompt() kan köra
                    // när sleep är slut. Vi sätter in prompten i kön EFTER sleep för att
                    // undvika att en annan prompt snokar in sig och tar platsen.
                    let waitTime = errorRecoveryManager.backoffWaitTime()
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
                        self.queuedPrompts.insert(prompt, at: 0)
                        self.processNextQueuedPrompt()
                    }
                } else {
                    // Inga fler retries — återställ räknaren för nästa konversation.
                    errorRecoveryManager.resetRetryCounter()
                    processNextQueuedPrompt()
                }

                saveCurrentCodeThread(userPrompt: prompt)
            }
        }
    }

    @MainActor
    private func updateCodeMessage(id: String, update: (inout Message) -> Void) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        update(&messages[index])
    }

    private func agentType(for mode: AgentMode, prompt: String) -> AgentType {
        switch mode {
        case .auto:
            // Multi-layer intelligent routing: SmartRouter (context-aware) + AdaptivePersonality (history-aware).
            // SmartRouter evaluates current repo/build state and keyword patterns.
            // AdaptivePersonality uses long-term agent performance metrics.
            // High confidence when both agree; SmartRouter wins otherwise (more context-aware).
            let smartDecision = smartRouter.smartRoute(for: prompt)
            let adaptiveRecommendation = adaptivePersonality.selectOptimalAgent(for: prompt)
            if smartDecision.confidence >= 0.85 {
                // High-confidence SmartRouter decision — trust it unconditionally.
                return smartDecision.agent
            }
            if smartDecision.agent == adaptiveRecommendation {
                // Both agree — high confidence composite signal.
                return smartDecision.agent
            }
            // Low-confidence SmartRouter + disagreement: fall back to AdaptivePersonality
            // which has more stable, history-derived signal.
            return adaptiveRecommendation
        case .architect: return .architect
        case .coder: return .coder
        case .debug: return .debug
        case .plan: return .plan
        case .chat: return .chat
        }
    }

    private func codeSystemPrompt(for agent: AgentType, context: String) -> String {
        let professionLine = storage.settings.profession.isEmpty
            ? ""
            : "\n- Användarens roll: \(storage.settings.profession)"
        let customLine = storage.settings.customInstructions.isEmpty
            ? ""
            : "\n- Anpassade instruktioner: \(storage.settings.customInstructions)"
        let memoryLine = (storage.settings.memoryEnabled && !storage.settings.contextFile.isEmpty)
            ? "\n- Sparad kontext: \(storage.settings.contextFile)"
            : ""
        let languageInstruction = storage.settings.language == "en"
            ? "Svara på engelska."
            : "Svara på svenska om inte användaren specifikt ber om ett annat språk."

        return """
        \(SystemPrompts.forAgent(agent))

        ANVÄNDARKONTEXT:\(professionLine)
        - Svarsformat: \(storage.settings.answerFormat.promptLabel)
        - Svarslängd: \(storage.settings.answerLength.promptLabel)\(customLine)\(memoryLine)
        - Språk: \(languageInstruction)

        IDE-ARBETSFLÖDE — KRITISKA REGLER:
        1. Läs repo-kontexten NOGA innan du svarar. Allt du behöver veta om koden finns där.
        2. Om filutdrag finns: använd dem som primär källa. Generella råd är sekundärt.
        3. Ge alltid det minsta korrekta nästa steget: konkret fix, exakt kod, eller tydlig diagnos.
        4. Om du föreslår en kodändring: ange filväg, var i filen (rad/funktion), varför, och risk.
        5. Om du saknar en kritisk fil: namnge den och förklara varför du behöver den.
        6. För buggar: Rotorsak → Fix → Verifiering. Inte långa generella resonemang.
        7. Om GitHub-data saknas (inget repo, ingen token): erkänn det kort och ge nästa UI-steg.
        8. Skriv aldrig rollnamn som "User:", "Human:", eller "Assistant:".
        9. Dina svar ska kännas som en senior kollega som genuint vill hjälpa — precist och varmt.

        REPO-KONTEXT (verktygsresultat):
        \(context)
        """
    }

    private func localCodePrompt(agent: AgentType, context: String, prompt: String) -> String {
        let history = recentCodeMessages(excludingLastAssistant: true, excludingLatestUser: true)
            .map { "\($0.role == "user" ? "Användare" : "Ikarus"): \($0.content)" }
            .joined(separator: "\n\n")

        return """
        \(codeSystemPrompt(for: agent, context: context))

        Senaste kodkonversation:
        \(history)

        Uppgift:
        \(prompt)
        """
    }

    private func recentCodeMessages(excludingLastAssistant: Bool, excludingLatestUser: Bool = false) -> [OpenRouterMessage] {
        var history = messages
        // Ta bort det sista assistant-meddelandet om det är tomt ELLER pågår streaming (delvis innehåll)
        if excludingLastAssistant, let last = history.last, last.role == .assistant,
           last.content.isEmpty == true || last.isStreaming == true {
            history.removeLast()
        }
        if excludingLatestUser, history.last?.role == .user {
            history.removeLast()
        }

        return history
            .filter { $0.role == .user || $0.role == .assistant }
            .suffix(8)
            .map { OpenRouterMessage(role: $0.role.rawValue, content: $0.content) }
    }

    private func buildCodeContext(for agent: AgentType, prompt: String) async -> String {
        guard github.isConfigured else {
            return """
            GitHub: Token saknas.
            Verktygsstatus: Repo- och filverktyg kunde inte köras. Be användaren lägga in GitHub-token i Inställningar eller välj en lokal/extern filkontext.
            Aktiv agent: \(agent.displayName)
            """
        }
        guard let repo = github.currentRepo else {
            return """
            GitHub: Inget repo valt i Ikarus Code.
            Verktygsstatus: Repo-verktyg redo men saknar vald repository. Be användaren välja repo/branch via GitHub-knappen, eller svara generellt om uppgiften inte kräver repo.
            Aktiv agent: \(agent.displayName)
            """
        }

        let branch = github.selectedBranch ?? repo.selectedBranch ?? repo.defaultBranch
        // Sanera repo-namn och branch mot newline-injektion i system-prompten.
        let safeRepoName = repo.fullName.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let safeBranch = branch.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        var sections = [
            "GitHub repo: \(safeRepoName)",
            "Aktiv branch: \(safeBranch)",
            "Vald agent: \(agent.displayName)",
            "Buildstatus: \(buildStatusSummary)"
        ]

        do {
            let files = try await withTimeout(seconds: 8) {
                try await github.listRepoFiles(ownerRepo: repo.fullName, branch: branch)
            }
            let relevant = relevantFiles(from: files, prompt: prompt, agent: agent)
            if !relevant.isEmpty {
                sections.append("Mest relevanta filer:\n\(relevant.prefix(24).map { "- \($0)" }.joined(separator: "\n"))")
            }

            let snippets = await fileSnippets(ownerRepo: repo.fullName, branch: branch, files: Array(relevant.prefix(4)))
            if !snippets.isEmpty {
                sections.append("Filutdrag för analys:\n\(snippets.joined(separator: "\n\n"))")
            }

            let commits = try? await withTimeout(seconds: 4) {
                try await github.listRecentCommits(ownerRepo: repo.fullName, branch: branch, limit: 5)
            }
            if let commits, !commits.isEmpty {
                sections.append("Senaste commits:\n\(commits.map { "- \($0.sha) \($0.message) (\($0.author))" }.joined(separator: "\n"))")
            }
        } catch {
            githubError = error.localizedDescription
            sections.append("GitHub-filkontext kunde inte hämtas: \(error.localizedDescription)")
        }

        return sections.joined(separator: "\n")
    }

    private func relevantFiles(from files: [String], prompt: String, agent: AgentType) -> [String] {
        let preferredExtensions = ["swift", "md", "json", "yml", "yaml", "xcodeproj", "pbxproj"]
        let promptTerms = Set(prompt
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 })
        let mentioned = mentionedFileHints(in: prompt)

        return files
            .filter { path in
                let ext = (path as NSString).pathExtension.lowercased()
                return preferredExtensions.contains(ext) || path.localizedCaseInsensitiveContains("Package.swift")
            }
            .map { path -> (String, Int) in
                let lower = path.lowercased()
                let fileName = (path as NSString).lastPathComponent.lowercased()
                var score = 0

                if mentioned.contains(where: { lower.contains($0) }) { score += 90 }
                if promptTerms.contains(where: { lower.contains($0) || fileName.contains($0) }) { score += 28 }
                if lower.hasSuffix(".swift") { score += 12 }
                if lower.contains("/views/") || lower.contains("view.swift") { score += prompt.localizedCaseInsensitiveContains("ui") || prompt.localizedCaseInsensitiveContains("vy") ? 18 : 4 }
                if lower.contains("/services/") || lower.contains("service.swift") { score += 10 }
                if lower.contains("/models/") { score += 7 }
                if lower.contains("test") { score += agent == .debug ? 9 : 2 }
                if lower.contains("package.swift") || lower.contains(".xcodeproj") || lower.contains("project.pbxproj") { score += agent == .debug ? 14 : 5 }
                if lower.contains("readme") || lower.contains("architecture") { score += agent == .architect ? 14 : 3 }
                score -= max(0, path.count - 80) / 20
                return (path, score)
            }
            .sorted { lhs, rhs in
                if lhs.1 == rhs.1 { return lhs.0 < rhs.0 }
                return lhs.1 > rhs.1
            }
            .map(\.0)
            .prefix(50)
            .map { $0 }
    }

    private func mentionedFileHints(in prompt: String) -> [String] {
        let pattern = #"[\w\-/]+(?:\.swift|\.md|\.json|\.yml|\.yaml|\.pbxproj|Package\.swift)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let range = NSRange(prompt.startIndex..<prompt.endIndex, in: prompt)
        return regex.matches(in: prompt, range: range).compactMap { match in
            guard let swiftRange = Range(match.range, in: prompt) else { return nil }
            return String(prompt[swiftRange]).lowercased()
        }
    }

    private func fileSnippets(ownerRepo: String, branch: String, files: [String]) async -> [String] {
        var snippets: [String] = []
        for path in files {
            guard snippets.count < 4 else { break }
            do {
                let content = try await withTimeout(seconds: 5) {
                    try await github.getRepoFileContent(ownerRepo: ownerRepo, path: path, branch: branch)
                }
                let trimmed = compactSnippet(content)
                guard !trimmed.isEmpty else { continue }
                snippets.append("""
                ```\(languageHint(for: path)) \(path)
                \(trimmed)
                ```
                """)
            } catch {
                snippets.append("Kunde inte läsa \(path): \(error.localizedDescription)")
            }
        }
        return snippets
    }

    private func compactSnippet(_ content: String) -> String {
        let lines = content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
        let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let selected = nonEmpty.prefix(60)
        let snippet = selected.joined(separator: "\n")
        return String(snippet.prefix(5_500))
    }

    private func withTimeout<T>(seconds: Double, operation: @escaping () async throws -> T) async throws -> T {
        let timeoutNanoseconds = UInt64(seconds * 1_000_000_000)

        return try await withThrowingTaskGroup(of: T?.self) { group in
            _ = group.addTaskUnlessCancelled {
                do {
                    return try await operation()
                } catch {
                    throw error
                }
            }

            _ = group.addTaskUnlessCancelled {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil  // timeout signal
            }

            defer { group.cancelAll() }

            while let result = try await group.next() {
                if let value = result {
                    return value
                } else {
                    // Timeout reached
                    throw CodeAgentError.timeout
                }
            }

            throw CodeAgentError.timeout
        }
    }

    private func languageHint(for path: String) -> String {
        switch (path as NSString).pathExtension.lowercased() {
        case "swift": return "swift"
        case "json": return "json"
        case "yml", "yaml": return "yaml"
        case "md": return "markdown"
        default: return "text"
        }
    }

    private func initialAgentSteps(agent: AgentType, context: String) -> [Message.ThinkingStep] {
        let hasRepo = github.currentRepo != nil
        let hasSnippets = context.contains("Filutdrag för analys")

        let repoStep: String
        if !hasRepo {
            repoStep = "Ingen repo kopplad — arbetar utan filkontext"
        } else if hasSnippets {
            repoStep = "Hämtade relevanta filer och utdrag"
        } else {
            repoStep = "Läste repo-struktur och branch"
        }

        let finalStep: String
        switch agent {
        case .debug:     finalStep = hasSnippets ? "Analyserar koden för felorsak" : "Analyserar felbeskrivningen"
        case .coder:     finalStep = hasSnippets ? "Planerar implementation mot koden" : "Skriver implementation"
        case .architect: finalStep = "Studerar systemets struktur"
        case .plan:      finalStep = "Bryter ned uppgiften i steg"
        case .chat:      finalStep = "Formulerar svar"
        case .auto:      finalStep = "Koordinerar rätt approach"
        }

        return [
            Message.ThinkingStep(title: agentActivationLabel(agent), isComplete: true),
            Message.ThinkingStep(title: repoStep, isComplete: true),
            Message.ThinkingStep(title: finalStep, isComplete: false, isAnimating: true)
        ]
    }

    private func startingAgentSteps(agent: AgentType) -> [Message.ThinkingStep] {
        [
            Message.ThinkingStep(title: agentActivationLabel(agent), isComplete: true),
            Message.ThinkingStep(title: "Hämtar repo-kontext och filer", isComplete: false, isAnimating: true),
            Message.ThinkingStep(title: "Förbereder analys", isComplete: false, isAnimating: false)
        ]
    }

    /// Skapar ett naturligt, varmt aktiveringsmeddelande per agent.
    private func agentActivationLabel(_ agent: AgentType) -> String {
        switch agent {
        case .auto:      return "Analyserar och väljer rätt approach"
        case .architect: return "Arkitekt aktiv — tittar på helhetsbilden"
        case .coder:     return "Kodare aktiv — redo att implementera"
        case .debug:     return "Debugger aktiv — spårar felet"
        case .plan:      return "Planerare aktiv — strukturerar arbetet"
        case .chat:      return "Mentor aktiv — förbereder förklaring"
        }
    }

    private func mergedThinking(existing: [Message.ThinkingStep]?, generated: [Message.ThinkingStep]) -> [Message.ThinkingStep]? {
        var seen = Set<String>()
        let merged = ((existing ?? []) + generated).filter { step in
            let key = step.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty, !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
        // Allow up to 6 steps so API-generated thinking doesn't push out the initial steps.
        return merged.isEmpty ? nil : Array(merged.prefix(6))
    }

    private func completeThinking(_ steps: [Message.ThinkingStep]?) -> [Message.ThinkingStep]? {
        guard let steps, !steps.isEmpty else { return steps }
        return steps.map { step in
            Message.ThinkingStep(id: step.id, title: step.title, isComplete: true, isAnimating: false)
        }
    }

    private func refreshBuildStatus() {
        let now = Date()
        guard now.timeIntervalSince(lastBuildRefresh) > 5 else { return }
        // Sätt lastBuildRefresh omedelbart (innan Task startar) för att undvika att parallella
        // anrop (onAppear + onChange) båda passerar guard-kontrollen.
        lastBuildRefresh = now
        Task { @MainActor in
            buildStatus = await github.getBuildStatus()
            githubError = nil
        }
    }

    private func saveCurrentCodeThread(userPrompt: String) {
        guard !storage.settings.incognitoMode else { return }
        let preview = messages.last(where: { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?.content ?? userPrompt
        let repo = github.currentRepo
        if currentThread == nil {
            let thread = ConversationThread(
                title: String(userPrompt.prefix(56)),
                preview: String(preview.prefix(140)),
                timestamp: Date(),
                messages: messages,
                isCodeThread: true,
                repoName: repo?.fullName,
                branchName: github.selectedBranch ?? repo?.selectedBranch ?? repo?.defaultBranch,
                isPushed: repo != nil
            )
            currentThread = thread
            storage.addThread(thread)
        } else {
            currentThread?.preview = String(preview.prefix(140))
            currentThread?.timestamp = Date()
            currentThread?.messages = messages
            currentThread?.isCodeThread = true
            currentThread?.repoName = repo?.fullName
            currentThread?.branchName = github.selectedBranch ?? repo?.selectedBranch ?? repo?.defaultBranch
            currentThread?.isPushed = repo != nil
            if let currentThread {
                storage.updateThread(currentThread)
            }
        }
    }

    private func handleBuildStatusTap() {
        guard github.currentRepo != nil else {
            githubError = "Välj ett GitHub-repo först."
            withAnimation { showBuildStatus = true }
            return
        }
        // Guard mot dubbla build-triggers om knappen trycks snabbt två gånger.
        guard !isBuildTriggering else { return }
        isBuildTriggering = true

        Task { @MainActor in
            defer { isBuildTriggering = false }
            withAnimation { showBuildStatus = true }
            githubError = nil
            do {
                buildStatus = try await github.triggerBuild()
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                buildStatus = await github.getBuildStatus()
            } catch {
                githubError = error.localizedDescription
                buildStatus = .failure(errorCount: 1, lastBuild: Date())
            }
        }
    }

    private func dismissKeyboard() {
        inputFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var repoLabel: String {
        guard let repo = github.currentRepo else { return "Repo" }
        let branch = github.selectedBranch ?? repo.selectedBranch ?? repo.defaultBranch
        return "\(repo.name):\(branch)"
    }

    private var activeAgentLabel: String {
        if selectedAgent == .auto, let routedAgent {
            return "AUTO -> \(routedAgent.displayName)"
        }
        return selectedAgent.rawValue
    }

    private var activeAgentIcon: String {
        if selectedAgent == .auto, let routedAgent {
            return routedAgent.sfSymbol
        }
        return selectedAgent.icon
    }

    private var buildStatusSummary: String {
        switch buildStatus {
        case .idle:
            return "idle"
        case .building:
            return "building"
        case .success:
            return "success"
        case .failure:
            return "failure"
        }
    }

    // MARK: - Computed helpers
    private var buildStatusIcon: String {
        switch buildStatus {
        case .idle:     return "hammer"
        case .building: return "hammer.fill"
        case .success:  return "checkmark.circle.fill"
        case .failure:  return "xmark.circle.fill"
        }
    }

    private var buildStatusColor: Color {
        switch buildStatus {
        case .idle:     return textFaint
        case .building: return teal
        case .success:  return Color(hex: "34C759")
        case .failure:  return Color(hex: "FF3B30")
        }
    }
}

private enum CodeAgentError: LocalizedError {
    case timeout

    var errorDescription: String? {
        switch self {
        case .timeout:
            return "Verktyget tog för lång tid och avbröts."
        }
    }
}

private struct CodeProTitle: View {
    @State private var shimmer = false

    var body: some View {
        HStack(spacing: 6) {
            Text("Ikarus")
                .foregroundColor(Color(hex: "1E1E1E"))
                .overlay(glossMask)
            Text("Code")
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.black.opacity(0.42), Color(hex: "2A7A7F").opacity(0.72), Color.black.opacity(0.35)],
                        startPoint: shimmer ? .trailing : .leading,
                        endPoint: shimmer ? .leading : .trailing
                    )
                )
        }
        .font(.system(size: 30, weight: .regular))
        .shadow(color: Color(hex: "2A7A7F").opacity(0.18), radius: 12, x: 0, y: 3)
        .onAppear {
            withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) {
                shimmer = true
            }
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

#Preview {
    CodeView()
}
