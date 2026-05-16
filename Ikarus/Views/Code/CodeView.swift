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
    @ObservedObject private var adaptivePersonality = AdaptiveAgentPersonality.shared
    @ObservedObject private var errorRecoveryManager = ErrorRecoveryManager.shared
    @ObservedObject private var conversationExporter = ConversationExporter.shared

    @State private var selectedAgent: AgentMode = .auto
    @State private var showExportOptions = false
    @State private var routedAgent: AgentType?
    @State private var selectedModel: AIModel = AIModel.model(by: "qwen3.6-plus") ?? .defaultModel
    @State private var inputText: String = ""
    @State private var messages: [Message] = []
    @State private var currentThread: ConversationThread?
    @State private var isStreaming: Bool = false
    @State private var showGitHubSetup: Bool = false
    @State private var showModelSelector: Bool = false
    @State private var buildStatus: CodeThread.BuildStatus = .idle
    @State private var previousBuildStatus: CodeThread.BuildStatus = .idle
    @State private var keyboardFrame: CGRect = .zero
    @State private var queuedPrompts: [String] = []
    @State private var lastBuildRefresh: Date = .distantPast
    @State private var isBuildTriggering: Bool = false
    @State private var showClearConfirmation: Bool = false
    @State private var showCloneBranchAlert: Bool = false
    @State private var cloneBranchName: String = ""
    @State private var isCloneBranchRunning: Bool = false
    @FocusState private var inputFocused: Bool

    // Konversationsgeneration: ökas vid clearConversation() så att orphan Tasks
    // (som är kvar från en rensad konversation) kan avbryta sig själva tidigt.
    @State private var conversationGeneration: Int = 0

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

                    // Meddelandeflöde
                    if messages.isEmpty {
                        emptyCodeState
                    } else {
                        messageList
                    }
                }
                .padding(.bottom, codeInputReserveHeight)

                inputBar
                    .padding(.bottom, codeInputBottomPadding(in: geometry))
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .sheet(isPresented: $showGitHubSetup) {
            GitHubSetupSheet()
        }
        .onChange(of: showGitHubSetup) { _, isShown in
            if !isShown {
                // Stoppa monitorn bara om inget repo är valt — annars fortsätter den köra.
                // (selectRepo() startar monitorn när ett repo väljs; stänger sheetet utan repo → stopp.)
                if github.currentRepo == nil {
                    github.stopMonitoringBuildStatus()
                } else {
                    // Refresha byggstatus direkt när sheetet stängs (nytt repo kan ha valts)
                    refreshBuildStatus()
                }
            }
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel, availableModels: AIModel.allModels)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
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
        .onChange(of: buildStatus) { oldStatus, newStatus in
            guard oldStatus != newStatus else { return }
            // Rensa kontextkachen vid alla statusändringar — annars skickas stale
            // buildStatusSummary till nästa agentprompt.
            contextCache.removeAll()
            switch newStatus {
            case .success, .failure:
                // Injicera bara slutresultatet — .building visas bara via build-ikonen i inputbaren.
                injectBuildStatusMessage(status: newStatus)
            case .building, .idle:
                break
            @unknown default:
                break
            }
            previousBuildStatus = newStatus
        }
    }

    private var codeInputReserveHeight: CGFloat {
        inputFocused ? 100 : 110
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
        HStack(spacing: 10) {
            Button {
                showGitHubSetup = true
            } label: {
                HStack(spacing: 6) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: github.currentRepo == nil ? "folder.badge.plus" : "arrow.branch")
                            .font(.system(size: 13))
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
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(github.currentRepo == nil ? Color(hex: "E8E7E3") : teal.opacity(0.10))
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(github.currentRepo == nil ? "Koppla GitHub-repo" : "GitHub: \(repoLabel)")

            Spacer()

            Button {
                if !messages.isEmpty { showClearConfirmation = true }
            } label: {
                Image(systemName: "trash.circle")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundColor(!messages.isEmpty ? CodeTokens.errorRed.opacity(0.7) : textFaint)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(messages.isEmpty)
            .accessibilityLabel("Rensa konversation")
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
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
                Menu {
                    Button {
                        showModelSelector = true
                    } label: {
                        Label("Byt modell — \(selectedModel.name)", systemImage: "cpu")
                    }
                    Button {
                        guard github.currentRepo != nil else { return }
                        cloneBranchName = ""
                        showCloneBranchAlert = true
                    } label: {
                        Label("Klona branch", systemImage: "arrow.branch")
                    }
                    .disabled(github.currentRepo == nil)
                    Divider()
                    Button {
                        showExportOptions = true
                    } label: {
                        Label("Dela konversation", systemImage: "square.and.arrow.up")
                    }
                    .disabled(messages.isEmpty)
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: github.currentRepo == nil ? "folder.badge.plus" : "folder.fill.badge.person.crop")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(github.currentRepo == nil ? Color(hex: "3A3A3C") : teal)
                            .frame(width: 32, height: 32)
                            .background(CodeTokens.inputBg)
                            .clipShape(Circle())
                        if github.currentRepo != nil {
                            Circle()
                                .fill(CodeTokens.successGreen)
                                .frame(width: 8, height: 8)
                                .offset(x: 2, y: -2)
                        }
                    }
                } primaryAction: {
                    showGitHubSetup = true
                }
                .accessibilityLabel("GitHub-åtgärder")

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

                Button { handleBuildStatusTap() } label: {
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

    private func injectBuildStatusMessage(status: CodeThread.BuildStatus) {
        let content: String
        let formatter = RelativeDateTimeFormatter()
        switch status {
        case .success(let date):
            content = "✓ Bygget lyckades \(formatter.localizedString(for: date, relativeTo: Date()))"
        case .failure(let count, let date):
            let plural = count == 1 ? "fel" : "fel"
            content = "✗ Bygget misslyckades — \(count) \(plural) \(formatter.localizedString(for: date, relativeTo: Date()))"
        default:
            return
        }
        let systemMsg = Message(
            id: UUID().uuidString,
            role: .system,
            content: content,
            timestamp: Date()
        )
        withAnimation { messages.append(systemMsg) }
    }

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
        // Öka generationsräknaren — in-flight Tasks kontrollerar detta och avbryter sig
        // tidigt så att de inte gör onödiga GitHub-anrop eller skriver till messages.
        conversationGeneration &+= 1
        isStreaming = false
        messages = []
        queuedPrompts = []
        currentThread = nil
        inputText = ""
        contextCache.removeAll()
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
                let successMsg = Message(
                    id: UUID().uuidString,
                    role: .system,
                    content: "✓ Branch \"\(name)\" skapad och aktiv",
                    timestamp: Date()
                )
                withAnimation { messages.append(successMsg) }
            } catch {
                let errMsg = Message(
                    id: UUID().uuidString,
                    role: .system,
                    content: "⚠ Kunde inte skapa branch: \(error.localizedDescription)",
                    timestamp: Date()
                )
                withAnimation { messages.append(errMsg) }
            }
        }
    }

    private func processNextQueuedPrompt() {
        // Race condition guard: kolla isStreaming FÖRE vi tar från kön
        guard !isStreaming, !queuedPrompts.isEmpty else { return }

        // OpenRouter config guard — ge direkt feedback i chatten istället för att hänga
        guard openRouter.isConfigured else {
            let prompt = queuedPrompts.removeFirst()
            let userMsg = Message(id: UUID().uuidString, role: .user, content: prompt, timestamp: Date())
            withAnimation { messages.append(userMsg) }
            let cfgMsg = Message(id: UUID().uuidString, role: .system,
                                 content: "⚠ Ingen API-nyckel — lägg till OpenRouter-nyckel i Inställningar.",
                                 timestamp: Date())
            withAnimation { messages.append(cfgMsg) }
            processNextQueuedPrompt()
            return
        }

        // Sätt isStreaming direkt för att förhindra dubbla anrop om processNextQueuedPrompt
        // anropas igen innan Task börjar köra
        isStreaming = true
        let prompt = queuedPrompts.removeFirst()
        let model = selectedModel
        let agentMode = selectedAgent
        // Spara generationen vid Task-start — om den ändras (clearConversation) avbryter Tasken sig
        let myGeneration = conversationGeneration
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

                // Generationscheck: om konversationen rensades under GitHub-hämtningen avbryter vi här.
                // updateCodeMessage hoppar tyst om ID saknas, men vi undviker onödiga API-anrop.
                guard conversationGeneration == myGeneration else {
                    isStreaming = false
                    return
                }

                updateCodeMessage(id: assistantMessageId) { message in
                    message.thinkingSteps = initialAgentSteps(agent: agentType, context: codeContext)
                    message.isStreaming = true
                }
                if model.isLocal {
                    let result = await LocalModelService.shared.streamResponseWithThinking(
                        prompt: localCodePrompt(agent: agentType, context: codeContext, prompt: prompt),
                        modelId: model.id,
                        maxTokens: 2000,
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
                        temperature: temperature(for: agentType),
                        maxTokens: 4000,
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
                    let rawFinal = messages.first(where: { $0.id == assistantMessageId })?.content ?? streamedContent
                    let finalContent = rawFinal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "*(Inget svar från modellen — kontrollera API-nyckel och modell-ID.)*"
                        : rawFinal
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
                // Hämta finalMsg EFTER att parsed.content skrivits — annars loggas oparsad content.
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

    private func temperature(for agent: AgentType) -> Double {
        switch agent {
        case .debug:     return 0.2
        case .coder:     return 0.25
        case .architect: return 0.4
        case .plan:      return 0.4
        case .auto:      return 0.35
        case .chat:      return 0.6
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

        // Opt #9: Kontextkache med TTL — undvik redundanta GitHub-anrop per prompt.
        // Cachekey inkluderar agenttypen eftersom kontexten innehåller "Vald agent: X".
        // Utan agenttyp i nyckeln kan Coder och Debug dela samma cachat kontext med fel agentnamn.
        let cacheKey = "\(repo.fullName):\(branch):\(agent.rawValue)"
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
            let msg = Message(id: UUID().uuidString, role: .system,
                              content: "⚠ Välj ett GitHub-repo för att trigga bygget.", timestamp: Date())
            withAnimation { messages.append(msg) }
            return
        }
        guard !isBuildTriggering else { return }
        isBuildTriggering = true

        Task { @MainActor in
            defer { isBuildTriggering = false }
            do {
                buildStatus = try await github.triggerBuild()
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                buildStatus = await github.getBuildStatus()
            } catch {
                let errMsg = Message(id: UUID().uuidString, role: .system,
                                     content: "⚠ Byggfel: \(error.localizedDescription)", timestamp: Date())
                withAnimation { messages.append(errMsg) }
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
        @unknown default: return "unknown"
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
