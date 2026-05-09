import SwiftUI

// MARK: - Design Tokens
// Centraliserade färg- och layoutkonstanter. Ändra här, slår igenom i hela vyn.
private enum CodeTokens {
    static let teal        = Color(hex: "2A7A7F")
    static let bg          = Color(hex: "F9F9F9")
    static let textPrimary = Color(hex: "1A1A1A")
    static let textMuted   = Color(hex: "8E8E93")
    static let textFaint   = Color(hex: "BCBCBE")
    static let inputBg     = Color(hex: "F2F2F2")
    static let errorRed    = Color(hex: "FF3B30")
    static let successGreen = Color(hex: "34C759")

    // Layout
    static let maxQueueSize = 10
    static let historyWindowSize = 12   // Antal meddelanden att skicka som historik
    static let maxRetries = 5           // Utökat från 3 för längre retry-window
    static let contextCacheTTL: TimeInterval = 90   // Sekunder innan GitHub-kontext anses stale
}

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
    @State private var showClearConfirmation: Bool = false
    @State private var showCloneBranchAlert: Bool = false
    @State private var cloneBranchName: String = ""
    @State private var isCloneBranchRunning: Bool = false
    @State private var cloneStatusMessage: String?
    @FocusState private var inputFocused: Bool
    @State private var suggestedTemplates: [PromptTemplate] = []

    // Kontext-cache: nyckel = "owner/repo:branch", värde = (datum, kontext-string)
    @State private var contextCache: [String: (date: Date, context: String)] = [:]

    // Kortare alias för design-tokens (backward compat med befintlig layout-kod)
    private let teal        = CodeTokens.teal
    private let bg          = CodeTokens.bg
    private let textPrimary = CodeTokens.textPrimary
    private let textMuted   = CodeTokens.textMuted
    private let textFaint   = CodeTokens.textFaint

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
                                    .foregroundColor(CodeTokens.errorRed)
                                    .padding(.horizontal, 12)
                                    .padding(.bottom, 8)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Branch-klon-status
                    if let msg = cloneStatusMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12))
                            Text(msg)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(CodeTokens.successGreen)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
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
                    if inputFocused && !suggestedTemplates.isEmpty {
                        SmartPromptTemplates(templates: suggestedTemplates) { prompt in
                            inputText = prompt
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
                        // Accessibility: Haptic feedback vid swipe-bekräftelse (bug #26)
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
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
        .alert("Rensa konversation?", isPresented: $showClearConfirmation) {
            Button("Avbryt", role: .cancel) { }
            Button("Rensa", role: .destructive) {
                clearConversation()
            }
        } message: {
            Text("Alla meddelanden i denna konversation tas bort. Detta kan inte ångras.")
        }
        .alert("Klona branch", isPresented: $showCloneBranchAlert) {
            TextField("ny-branch-namn", text: $cloneBranchName)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            Button("Skapa") { performCloneBranch() }
            Button("Avbryt", role: .cancel) { cloneBranchName = "" }
        } message: {
            Text("Nytt namn för klon av \"\(github.selectedBranch ?? github.currentRepo?.defaultBranch ?? "main")\"")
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
            // Rensa kontext-cache när repo byts
            contextCache.removeAll()
            refreshBuildStatus()
        }
        .onChange(of: github.selectedBranch) { _, _ in
            // Rensa kontext-cache när branch byts
            contextCache.removeAll()
            refreshBuildStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            updateKeyboardFrame(notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
            updateKeyboardFrame(notification, forceHidden: true)
        }
        .onChange(of: inputFocused) { _, focused in
            guard focused else { suggestedTemplates = []; return }
            suggestedTemplates = promptTemplateService.suggestTemplates(
                for: contextManager.currentContext?.lastChangedFiles.first,
                agentType: agentType(for: selectedAgent, prompt: "")
            )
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
            .accessibilityLabel("Välj AI-modell: \(selectedModel.name)")

            // GitHub-knapp: visar tydlig grön indikator när repo är kopplat (bug #17)
            Button {
                showGitHubSetup = true
            } label: {
                HStack(spacing: 6) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: github.currentRepo == nil ? "folder.badge.plus" : "arrow.branch")
                            .font(.system(size: 12))
                        // Grön prick som bekräftar att repo är aktivt
                        if github.currentRepo != nil {
                            Circle()
                                .fill(CodeTokens.successGreen)
                                .frame(width: 7, height: 7)
                                .offset(x: 4, y: -4)
                        }
                    }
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
            .accessibilityLabel(github.currentRepo == nil ? "Koppla GitHub-repo" : "GitHub: \(repoLabel). Tryck för att ändra")

            Button {
                guard github.currentRepo != nil else {
                    githubError = "Välj ett repo innan du klonar en branch."
                    withAnimation { showBuildStatus = true }
                    return
                }
                cloneBranchName = ""
                showCloneBranchAlert = true
            } label: {
                ZStack {
                    Image(systemName: "arrow.branch")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(github.currentRepo == nil ? textFaint : teal)
                    if isCloneBranchRunning {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: teal))
                            .scaleEffect(0.6)
                    }
                }
                .frame(width: 32, height: 32)
                .background(Color.white)
                .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(github.currentRepo == nil || isCloneBranchRunning)
            .accessibilityLabel("Klona aktiv branch till ny branch")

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
            .accessibilityLabel("Visa konversationsinsikter")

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
            .accessibilityLabel("Exportera konversation")

            // Clear conversation button with confirmation (intelligence layer UI enhancement)
            Button {
                // Show confirmation alert before clearing
                if !messages.isEmpty {
                    showClearConfirmation = true
                }
            } label: {
                Image(systemName: "trash.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(!messages.isEmpty ? CodeTokens.errorRed : textFaint)
                    .frame(width: 32, height: 32)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .disabled(messages.isEmpty)
            .accessibilityLabel("Rensa konversation")

            // Build status-knapp med tooltip (bug #16)
            Button {
                handleBuildStatusTap()
            } label: {
                buildStatusIconView
            }
            .help(buildStatusTooltip)
            .accessibilityLabel(buildStatusAccessibilityLabel)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    // Beräknar om build pågår just nu (bug #25)
    private var isBuildInProgress: Bool {
        if case .building = buildStatus { return true }
        return false
    }

    // Mjuk build-statusikon som undviker snabb blinkning (bug #25)
    private var buildStatusIconView: some View {
        Image(systemName: buildStatusIcon)
            .font(.system(size: 17))
            .foregroundColor(buildStatusColor)
            .frame(width: 32, height: 32)
            .background(Color.white)
            .clipShape(Circle())
            .opacity(isBuildInProgress ? 0.7 : 1.0)
            .animation(
                isBuildInProgress
                    ? .easeInOut(duration: 1.2).repeatForever(autoreverses: true)
                    : .default,
                value: isBuildInProgress
            )
    }

    // MARK: - Empty State
    private var emptyCodeState: some View {
        VStack(spacing: 22) {
            Spacer()

            // Subdued, rolig animation som inte distraherar (bug #20)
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
            // Unified scroll handling: both count and streaming-content changes trigger scroll
            .onChange(of: messages.count) { _, _ in
                withAnimation(.linear(duration: 0.12)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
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
                // Konsekvent mappikon i input-bar (bug #23)
                Button { showGitHubSetup = true } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color(hex: "3A3A3C"))
                        .frame(width: 32, height: 32)
                        .background(CodeTokens.inputBg)
                        .clipShape(Circle())
                }
                .accessibilityLabel("Koppla GitHub-repo")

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
                .accessibilityLabel("Aktiv agent: \(activeAgentLabel)")

                Spacer()

                // Kö-chip med preview-tooltip när fler än en prompt köas (bug #22)
                if !queuedPrompts.isEmpty {
                    Text("\(queuedPrompts.count) i kö")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(teal)
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(teal.opacity(0.10))
                        .clipShape(Capsule())
                        .help(queuedPromptsTooltip)
                        .accessibilityLabel("\(queuedPrompts.count) meddelanden i kö")
                }

                Button { showBuildStatus.toggle() } label: {
                    Image(systemName: buildStatusIcon)
                        .font(.system(size: 15))
                        .foregroundColor(buildStatusColor)
                        .frame(width: 32, height: 32)
                        .background(CodeTokens.inputBg)
                        .clipShape(Circle())
                }
                .help(buildStatusTooltip)

                Button { sendMessage() } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? CodeTokens.textFaint : teal)
                        .clipShape(Circle())
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Skicka meddelande")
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
        .accessibilityLabel("Snabbval: \(title)")
    }

    // MARK: - Actions
    private func sendMessage() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        dismissKeyboard()

        // Bug #5: Max-queue-size guard mot obegränsad köuppbyggnad
        guard queuedPrompts.count < CodeTokens.maxQueueSize else {
            // Kassera äldsta prompt för att göra plats (FIFO-discard)
            queuedPrompts.removeFirst()
            queuedPrompts.append(prompt)
            return
        }

        queuedPrompts.append(prompt)
        processNextQueuedPrompt()
    }

    /// Clears conversation and thread with confirmation.
    private func clearConversation() {
        // Reset isStreaming so the input bar becomes active immediately.
        // Any in-flight Task will still finish, but updateCodeMessage silently
        // skips writes once its message ID is no longer in the array.
        isStreaming = false
        messages = []
        queuedPrompts = []
        currentThread = nil
        inputText = ""
        dismissKeyboard()
    }

    private func performCloneBranch() {
        let name = cloneBranchName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "-")
        guard !name.isEmpty, let repo = github.currentRepo else { return }
        let source = github.selectedBranch ?? repo.defaultBranch
        isCloneBranchRunning = true
        cloneBranchName = ""

        Task { @MainActor in
            defer { isCloneBranchRunning = false }
            do {
                try await github.createBranch(named: name, from: source)
                contextCache.removeAll()
                withAnimation {
                    cloneStatusMessage = "Branch \"\(name)\" skapad och aktiv"
                }
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                    withAnimation { cloneStatusMessage = nil }
                }
            } catch {
                githubError = "Kunde inte skapa branch: \(error.localizedDescription)"
                withAnimation { showBuildStatus = true }
            }
        }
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

            // Bug #14: Konsoliderat tracking — ett anrop per tjänst räcker
            // conversationMemory och conversationIntelligence spårar båda samma meddelande.
            // Vi håller båda för att inte bryta tjänsternas interna state, men gör ett
            // anrop vardera istället för potentiellt fler anrop uppströms.
            conversationMemory.addMessage(
                id: userMsg.id,
                content: prompt,
                agent: agentType,
                context: contextManager.currentContext?.lastChangedFiles.joined(separator: ", ")
            )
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
                    // Opt #10: Utökad historik (12 meddelanden = 6 rundor) istället för 8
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

                // Bug #21: Strukturerat felmeddelande med tydliga sektioner
                let errorMessage = formatErrorMessage(recovery: recovery, willRetry: willRetry)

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
                isStreaming = false

                if willRetry {
                    // Automatic retry med exponential backoff.
                    // Bug #15: Utökat retry-window med längre max-väntetid (60s)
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

    /// Formaterar ett strukturerat felmeddelande med tydliga sektioner (bug #21).
    private func formatErrorMessage(recovery: ErrorRecoveryStrategy, willRetry: Bool) -> String {
        var lines: [String] = ["**Fel uppstod**", "", recovery.error, "", "**Vad du kan göra:**"]
        for (idx, step) in recovery.recoverySteps.enumerated() {
            lines.append("\(idx + 1). \(step)")
        }
        lines.append("")
        if willRetry {
            lines.append("*Försöker automatiskt igen (försök \(recovery.retryCount)/\(CodeTokens.maxRetries))...*")
        } else {
            lines.append("*Max antal försök nått. Kontrollera inställningarna och försök manuellt.*")
        }
        return lines.joined(separator: "\n")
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
            let smartDecision = smartRouter.smartRoute(for: prompt)
            let adaptiveRecommendation = adaptivePersonality.selectOptimalAgent(for: prompt)
            if smartDecision.confidence >= 0.85 {
                return smartDecision.agent
            }
            if smartDecision.agent == adaptiveRecommendation {
                return smartDecision.agent
            }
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

    // Opt #10: Utökad historik — 12 meddelanden (6 rundor), capped at ~6000 tokens (~24k chars)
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

        var result: [OpenRouterMessage] = []
        var totalChars = 0
        let maxChars = 24_000 // ~6000 tokens at 4 chars/token

        // Build from end backwards, respecting history window size and token cap
        let eligibleMessages = history
            .filter { $0.role == .user || $0.role == .assistant }
            .suffix(CodeTokens.historyWindowSize)
            .reversed()
        for msg in eligibleMessages {
            let msgChars = msg.content.count
            if totalChars + msgChars <= maxChars {
                result.insert(OpenRouterMessage(role: msg.role.rawValue, content: msg.content), at: 0)
                totalChars += msgChars
            } else {
                // Token budget exceeded — truncate remaining messages
                break
            }
        }

        return result
    }

    // MARK: - Context Building (uppdelat i hjälpfunktioner, bug #29)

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

        // Opt #9: Kontextkache med TTL — undvik redundanta GitHub-anrop per prompt
        let cacheKey = "\(repo.fullName):\(branch)"
        if let cached = contextCache[cacheKey],
           Date().timeIntervalSince(cached.date) < CodeTokens.contextCacheTTL {
            // Cachat resultat är fortfarande färskt — returnera direkt
            return cached.context
        }

        // Sanera repo-namn och branch mot newline-injektion i system-prompten.
        let safeRepoName = repo.fullName.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let safeBranch = branch.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")

        var sections = [
            "GitHub repo: \(safeRepoName)",
            "Aktiv branch: \(safeBranch)",
            "Vald agent: \(agent.displayName)",
            "Buildstatus: \(buildStatusSummary)"
        ]

        // Opt #6/#8: Parallella GitHub-anrop — filer + commits hämtas samtidigt
        // buildGitHubContext kastar inte — do/catch är inte nödvändigt här
        let (fileSection, commitSection) = await buildGitHubContext(
            ownerRepo: repo.fullName,
            branch: branch,
            prompt: prompt,
            agent: agent
        )
        sections.append(contentsOf: fileSection)
        if let commitSection { sections.append(commitSection) }

        let context = sections.joined(separator: "\n")
        // Spara i cache
        contextCache[cacheKey] = (date: Date(), context: context)
        return context
    }

    /// Hämtar fil- och commit-kontext parallellt (bug #6/#8).
    private func buildGitHubContext(
        ownerRepo: String,
        branch: String,
        prompt: String,
        agent: AgentType
    ) async -> (fileSections: [String], commitSection: String?) {
        // Starta fil-lista och commits parallellt
        async let filesTask: [String] = {
            do {
                return try await withTimeout(seconds: 8) {
                    try await github.listRepoFiles(ownerRepo: ownerRepo, branch: branch)
                }
            } catch {
                return []
            }
        }()

        async let commitsTask: [GitHubCommitSummary]? = {
            try? await withTimeout(seconds: 4) {
                try await github.listRecentCommits(ownerRepo: ownerRepo, branch: branch, limit: 5)
            }
        }()

        // Await båda
        let (files, commits) = await (filesTask, commitsTask)

        var fileSections: [String] = []

        // Opt #7: relevantFiles() är nonisolated och kan köras fritt utan MainActor-hop.
        // Kör direkt — nonisolated funktioner kan anropas från vilken kontext som helst.
        let relevant: [String] = files.isEmpty
            ? []
            : relevantFiles(from: files, prompt: prompt, agent: agent)

        if !relevant.isEmpty {
            fileSections.append("Mest relevanta filer:\n\(relevant.prefix(24).map { "- \($0)" }.joined(separator: "\n"))")
        }

        // Opt #8: Hämta filinnehåll parallellt med async let (4 filer max)
        let snippets = await parallelFileSnippets(ownerRepo: ownerRepo, branch: branch, files: Array(relevant.prefix(4)))
        if !snippets.isEmpty {
            fileSections.append("Filutdrag för analys:\n\(snippets.joined(separator: "\n\n"))")
        }

        var commitSection: String?
        if let commits, !commits.isEmpty {
            commitSection = "Senaste commits:\n\(commits.map { "- \($0.sha) \($0.message) (\($0.author))" }.joined(separator: "\n"))"
        }

        return (fileSections, commitSection)
    }

    /// Hämtar upp till 4 filinnehåll parallellt med async let (opt #8).
    /// Kör på MainActor eftersom GitHubService är MainActor-isolerad.
    private func parallelFileSnippets(ownerRepo: String, branch: String, files: [String]) async -> [String] {
        // Fixed-arity async let is required for true parallelism in Swift concurrency.
        // fetchSnippet returns nil for out-of-range paths, so fewer than 4 files is safe.
        let capped = files.prefix(4)
        let p = (0..<4).map { capped.indices.contains($0) ? capped[capped.startIndex + $0] : nil }

        async let r0 = fetchSnippet(ownerRepo: ownerRepo, branch: branch, path: p[0])
        async let r1 = fetchSnippet(ownerRepo: ownerRepo, branch: branch, path: p[1])
        async let r2 = fetchSnippet(ownerRepo: ownerRepo, branch: branch, path: p[2])
        async let r3 = fetchSnippet(ownerRepo: ownerRepo, branch: branch, path: p[3])

        return await [r0, r1, r2, r3].compactMap { $0 }
    }

    private func fetchSnippet(ownerRepo: String, branch: String, path: String?) async -> String? {
        guard let path else { return nil }
        do {
            let content = try await withTimeout(seconds: 5) {
                try await self.github.getRepoFileContent(ownerRepo: ownerRepo, path: path, branch: branch)
            }
            let trimmed = compactSnippet(content)
            guard !trimmed.isEmpty else { return nil }
            return """
            ```\(languageHint(for: path)) \(path)
            \(trimmed)
            ```
            """
        } catch {
            return "Kunde inte läsa \(path): \(error.localizedDescription)"
        }
    }

    // MARK: - File Relevance Scoring (bug #30 — separat scoreFile())
    // Dessa funktioner är nonisolated: de tar bara värde-parametrar och muterar inget state.

    nonisolated private func relevantFiles(from files: [String], prompt: String, agent: AgentType) -> [String] {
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
                (path, scoreFile(path: path, promptTerms: promptTerms, mentioned: mentioned, agent: agent, prompt: prompt))
            }
            .sorted { lhs, rhs in
                if lhs.1 == rhs.1 { return lhs.0 < rhs.0 }
                return lhs.1 > rhs.1
            }
            .map(\.0)
            .prefix(50)
            .map { $0 }
    }

    /// Poängsätter en fil baserat på relevans för prompten och agenten (bug #30).
    nonisolated private func scoreFile(path: String, promptTerms: Set<String>, mentioned: [String], agent: AgentType, prompt: String) -> Int {
        let lower = path.lowercased()
        let fileName = (path as NSString).lastPathComponent.lowercased()
        var score = 0

        if mentioned.contains(where: { lower.contains($0) }) { score += 90 }
        if promptTerms.contains(where: { lower.contains($0) || fileName.contains($0) }) { score += 28 }
        if lower.hasSuffix(".swift") { score += 12 }
        if lower.contains("/views/") || lower.contains("view.swift") {
            score += (prompt.localizedCaseInsensitiveContains("ui") || prompt.localizedCaseInsensitiveContains("vy")) ? 18 : 4
        }
        if lower.contains("/services/") || lower.contains("service.swift") { score += 10 }
        if lower.contains("/models/") { score += 7 }
        if lower.contains("test") { score += agent == .debug ? 9 : 2 }
        if lower.contains("package.swift") || lower.contains(".xcodeproj") || lower.contains("project.pbxproj") {
            score += agent == .debug ? 14 : 5
        }
        if lower.contains("readme") || lower.contains("architecture") { score += agent == .architect ? 14 : 3 }
        score -= max(0, path.count - 80) / 20
        return score
    }

    nonisolated private func mentionedFileHints(in prompt: String) -> [String] {
        let pattern = #"[\w\-/]+(?:\.swift|\.md|\.json|\.yml|\.yaml|\.pbxproj|Package\.swift)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let range = NSRange(prompt.startIndex..<prompt.endIndex, in: prompt)
        return regex.matches(in: prompt, range: range).compactMap { match in
            guard let swiftRange = Range(match.range, in: prompt) else { return nil }
            return String(prompt[swiftRange]).lowercased()
        }
    }

    nonisolated private func compactSnippet(_ content: String) -> String {
        let lines = content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
        let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let selected = nonEmpty.prefix(60)
        let snippet = selected.joined(separator: "\n")
        return String(snippet.prefix(5_500))
    }

    nonisolated private func withTimeout<T: Sendable>(seconds: Double, operation: @escaping @Sendable () async throws -> T) async throws -> T {
        let timeoutNanoseconds = UInt64(seconds * 1_000_000_000)

        return try await withThrowingTaskGroup(of: T?.self) { group in
            _ = group.addTaskUnlessCancelled {
                return try await operation()
            }

            _ = group.addTaskUnlessCancelled {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil  // timeout signal
            }

            // Consume exactly the first result, then cancel the losing task.
            // The old while-loop could exit silently if both tasks were cancelled
            // before completing, leaving the function hanging forever.
            // nil here always means the timeout task fired — T is non-optional,
            // so the operation task can never produce nil.
            let first = try await group.next()
            group.cancelAll()
            guard let value = first ?? nil else { throw CodeAgentError.timeout }
            return value
        }
    }

    nonisolated private func languageHint(for path: String) -> String {
        switch (path as NSString).pathExtension.lowercased() {
        case "swift": return "swift"
        case "json": return "json"
        case "yml", "yaml": return "yaml"
        case "md": return "markdown"
        default: return "text"
        }
    }

    // Opt #12: Agent-specifika thinking steps (bug #12/#19)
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
        case .debug:     finalStep = hasSnippets ? "Söker efter buggens rotorsak i koden" : "Analyserar felbeskrivningen"
        case .coder:     finalStep = hasSnippets ? "Planerar implementation mot befintlig kod" : "Skriver implementation från grunden"
        case .architect: finalStep = "Studerar systemets struktur och beroenden"
        case .plan:      finalStep = "Bryter ned uppgiften i konkreta steg"
        case .chat:      finalStep = "Formulerar pedagogiskt svar"
        case .auto:      finalStep = "Koordinerar rätt approach för uppgiften"
        }

        return [
            Message.ThinkingStep(title: agentActivationLabel(agent), isComplete: true),
            Message.ThinkingStep(title: repoStep, isComplete: true),
            Message.ThinkingStep(title: finalStep, isComplete: false, isAnimating: true)
        ]
    }

    private func startingAgentSteps(agent: AgentType) -> [Message.ThinkingStep] {
        // Agent-specifik inledande step-text (bug #12/#19)
        let fetchStep: String
        switch agent {
        case .debug:     fetchStep = "Söker i repo efter relevanta filer och loggar"
        case .coder:     fetchStep = "Läser befintlig kod och filstruktur"
        case .architect: fetchStep = "Kartlägger systemets arkitektur och moduler"
        case .plan:      fetchStep = "Hämtar repo-kontext för att strukturera planen"
        case .chat:      fetchStep = "Läser kontext för genomtänkt svar"
        case .auto:      fetchStep = "Hämtar repo-kontext och väljer strategi"
        }

        let prepStep: String
        switch agent {
        case .debug:     prepStep = "Förbereder diagnostik"
        case .coder:     prepStep = "Förbereder implementation"
        case .architect: prepStep = "Förbereder arkitekturanalys"
        case .plan:      prepStep = "Förbereder planstruktur"
        case .chat:      prepStep = "Förbereder förklaring"
        case .auto:      prepStep = "Förbereder analys"
        }

        return [
            Message.ThinkingStep(title: agentActivationLabel(agent), isComplete: true),
            Message.ThinkingStep(title: fetchStep, isComplete: false, isAnimating: true),
            Message.ThinkingStep(title: prepStep, isComplete: false, isAnimating: false)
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

    // Opt #11: Mer aggressiv dedup i mergedThinking
    private func mergedThinking(existing: [Message.ThinkingStep]?, generated: [Message.ThinkingStep]) -> [Message.ThinkingStep]? {
        var seen = Set<String>()
        let merged = ((existing ?? []) + generated).filter { step in
            // Normalisera: ta bort skiljetecken och jämför substantiellt innehåll
            let key = step.title
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
                .components(separatedBy: CharacterSet.punctuationCharacters)
                .joined()
                .components(separatedBy: .whitespaces)
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            guard !key.isEmpty, !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
        return merged.isEmpty ? nil : Array(merged.prefix(8))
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
        // anrop (onAppear + onChange) båda passerar guard-kontrollen. (Bug #2: rate-limit är OK)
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
            guard var thread = currentThread else { return }
            thread.preview = String(preview.prefix(140))
            thread.timestamp = Date()
            thread.messages = messages
            thread.isCodeThread = true
            thread.repoName = repo?.fullName
            thread.branchName = github.selectedBranch ?? repo?.selectedBranch ?? repo?.defaultBranch
            thread.isPushed = repo != nil
            currentThread = thread
            storage.updateThread(thread)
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
        // Bug #1: Säker fallback — om routedAgent är nil (ingen prompt ännu) visas selectedAgent
        return selectedAgent.rawValue
    }

    private var activeAgentIcon: String {
        if selectedAgent == .auto, let routedAgent {
            return routedAgent.sfSymbol
        }
        // Bug #1: Säker fallback via selectedAgent.icon — crashar aldrig
        return selectedAgent.icon
    }

    private var buildStatusSummary: String {
        switch buildStatus {
        case .idle:     return "idle"
        case .building: return "building"
        case .success:  return "success"
        case .failure:  return "failure"
        }
    }

    // MARK: - Computed helpers

    // Bug #3: Exhaustive switch med default-fallback
    private var buildStatusIcon: String {
        switch buildStatus {
        case .idle:     return "hammer"
        case .building: return "hammer.fill"
        case .success:  return "checkmark.circle.fill"
        case .failure:  return "xmark.circle.fill"
        @unknown default: return "questionmark.circle"
        }
    }

    // Bug #3: Exhaustive switch med default-fallback
    private var buildStatusColor: Color {
        switch buildStatus {
        case .idle:     return textFaint
        case .building: return teal
        case .success:  return CodeTokens.successGreen
        case .failure:  return CodeTokens.errorRed
        @unknown default: return textMuted
        }
    }

    // Bug #16: Tooltip-text för build status
    private var buildStatusTooltip: String {
        switch buildStatus {
        case .idle:     return "Byggstatus: Inaktiv — tryck för att trigga ett nytt bygge"
        case .building: return "Byggstatus: Bygger nu..."
        case .success(let date): return "Byggstatus: Lyckades \(date.formatted(.relative(presentation: .named)))"
        case .failure(let count, let date): return "Byggstatus: Misslyckades (\(count) fel) \(date.formatted(.relative(presentation: .named)))"
        @unknown default: return "Byggstatus: Okänd"
        }
    }

    // Accessibility label för build status-knapp
    private var buildStatusAccessibilityLabel: String {
        switch buildStatus {
        case .idle:     return "Byggstatus: Inaktiv"
        case .building: return "Byggstatus: Pågår"
        case .success:  return "Byggstatus: Lyckades"
        case .failure(let count, _): return "Byggstatus: Misslyckades med \(count) fel"
        @unknown default: return "Byggstatus: Okänd"
        }
    }

    // Bug #22: Tooltip med preview av köade prompts
    private var queuedPromptsTooltip: String {
        guard !queuedPrompts.isEmpty else { return "" }
        let previews = queuedPrompts.prefix(3).enumerated().map { idx, p in
            "\(idx + 1). \(p.prefix(60))\(p.count > 60 ? "..." : "")"
        }
        let suffix = queuedPrompts.count > 3 ? "\n+\(queuedPrompts.count - 3) till" : ""
        return "I kö:\n" + previews.joined(separator: "\n") + suffix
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
                    // Opt #20: Mer subtil animation (lägre opacity, långsammare) för att inte distrahera
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.55),
                            Color(hex: "2A7A7F").opacity(0.55),
                            Color.black.opacity(0.45)
                        ],
                        startPoint: shimmer ? .trailing : .leading,
                        endPoint: shimmer ? .leading : .trailing
                    )
                )
        }
        .font(.system(size: 30, weight: .regular))
        .shadow(color: Color(hex: "2A7A7F").opacity(0.12), radius: 10, x: 0, y: 2)
        .onAppear {
            // Opt #20: Längre duration och autoreverses för mjukare loop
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
                        colors: [.clear, .white.opacity(0.45), .clear],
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
