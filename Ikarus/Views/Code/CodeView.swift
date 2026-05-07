import SwiftUI

// MARK: - CodeView
/// Ikarus Code — AI-assisterad kodutveckling med agent-routing och GitHub-integration.
struct CodeView: View {
    @StateObject private var storage   = StorageService.shared
    @StateObject private var openRouter = OpenRouterService.shared
    @StateObject private var github = GitHubService.shared
    @StateObject private var agentRouter = AgentRouter.shared

    @State private var selectedAgent: AgentMode = .auto
    @State private var routedAgent: AgentType?
    @State private var selectedModel: AIModel = AIModel.model(by: "qwen3.6-plus") ?? .defaultModel
    @State private var inputText: String = ""
    @State private var messages: [Message] = []
    @State private var isStreaming: Bool = false
    @State private var showGitHubSetup: Bool = false
    @State private var showModelSelector: Bool = false
    @State private var buildStatus: CodeThread.BuildStatus = .idle
    @State private var showBuildStatus: Bool = false
    @State private var githubError: String?
    @FocusState private var inputFocused: Bool

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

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
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                AgentChipBar(selectedAgent: $selectedAgent) { agent in
                    if agent != .auto, let model = AIModel.model(by: agent.defaultModel) {
                        selectedModel = model
                    }
                }
                inputBar
            }
            .padding(.top, 4)
            .padding(.bottom, inputFocused ? 2 : 8)
        }
        .sheet(isPresented: $showGitHubSetup) {
            GitHubSetupSheet()
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            selectedModel = AIModel.model(by: storage.settings.codeModelId) ?? AIModel.model(by: "qwen3.6-plus") ?? .defaultModel
            refreshBuildStatus()
        }
        .onChange(of: selectedModel) { model in
            storage.updateSetting(\.codeModelId, value: model.id)
        }
        .onChange(of: github.currentRepo?.fullName) { _ in
            refreshBuildStatus()
        }
        .onChange(of: github.selectedBranch) { _ in
            refreshBuildStatus()
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: showBuildStatus)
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

            VStack(spacing: 8) {
                codeSuggestion("Öppna senaste branch i GitHub repo")
                codeSuggestion("Sammanfatta ändringar och föreslå nästa steg")
                codeSuggestion("Hitta buggar i SwiftUI-vyn")
            }
            .padding(.horizontal, 18)

            Spacer()
            Spacer().frame(height: 118)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    private func quickStartCard(icon: String, title: String, subtitle: String, color: Color) -> some View {
        Button {
            if let mode = AgentMode(rawValue: title) {
                selectedAgent = mode
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: icon)
                        .font(.system(size: 16))
                        .foregroundColor(color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12))
                    .foregroundColor(textFaint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Message List
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(messages) { msg in
                        MessageBubble(message: msg)
                            .id(msg.id)
                    }
                    if isStreaming {
                        streamingIndicator
                    }
                    Color.clear.frame(height: 12).id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .simultaneousGesture(
                TapGesture().onEnded {
                    dismissKeyboard()
                }
            )
            .onChange(of: messages.count) { _ in
                withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
            }
            .onChange(of: messages.last?.content ?? "") { _ in
                withAnimation(.linear(duration: 0.12)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
    }

    private var streamingIndicator: some View {
        HStack(spacing: 6) {
            // ✦ Ikarus badge
            HStack(spacing: 4) {
                Text("✦")
                    .font(.system(size: 10))
                Text(selectedAgent.rawValue)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(teal)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(teal.opacity(0.10))
            .clipShape(Capsule())

            // Pulsande dots
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(textFaint)
                        .frame(width: 5, height: 5)
                        .opacity(0.4)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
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
                        .background(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isStreaming ? Color(hex: "BCBCBE") : teal)
                        .clipShape(Circle())
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isStreaming)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.075), radius: 18, x: 0, y: 7)
        )
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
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
        guard !prompt.isEmpty, !isStreaming else { return }
        let userMsg = Message(
            id: UUID().uuidString,
            role: .user,
            content: prompt,
            timestamp: Date()
        )
        withAnimation { messages.append(userMsg) }
        inputText = ""
        dismissKeyboard()
        isStreaming = true

        Task {
            let agentType = agentType(for: selectedAgent, prompt: prompt)
            routedAgent = agentType
            agentRouter.setAgent(agentType)
            let codeContext = await buildCodeContext(for: agentType)
            let aiMsg = Message(
                id: UUID().uuidString,
                role: .assistant,
                content: "",
                timestamp: Date(),
                thinkingSteps: selectedAgent == .auto ? [
                    Message.ThinkingStep(title: "AUTO valde \(agentType.displayName) utifrån frågan", isComplete: true),
                    Message.ThinkingStep(title: github.currentRepo == nil ? "Ingen GitHub-repo vald" : "Läser kontext från \(github.currentRepo?.fullName ?? "")", isComplete: true)
                ] : nil,
                modelUsed: selectedModel.id
            )
            messages.append(aiMsg)
            guard let index = messages.firstIndex(where: { $0.id == aiMsg.id }) else {
                isStreaming = false
                return
            }

            do {
                if selectedModel.isLocal {
                    messages[index].isStreaming = true
                    let result = await LocalModelService.shared.streamResponseWithThinking(
                        prompt: localCodePrompt(agent: agentType, context: codeContext, prompt: prompt),
                        modelId: selectedModel.id,
                        maxTokens: 700,
                        onUpdate: { partial in
                            messages[index].content = partial.content
                            messages[index].thinkingSteps = mergedThinking(existing: aiMsg.thinkingSteps, generated: partial.thinkingSteps)
                            messages[index].isStreaming = true
                        }
                    )
                    messages[index].content = result.content
                    messages[index].thinkingSteps = mergedThinking(existing: messages[index].thinkingSteps, generated: result.thinkingSteps)
                } else {
                    var requestMessages = [
                        OpenRouterMessage(role: "system", content: codeSystemPrompt(for: agentType, context: codeContext)),
                    ]
                    requestMessages.append(contentsOf: recentCodeMessages(excludingLastAssistant: true, excludingLatestUser: true))
                    requestMessages.append(OpenRouterMessage(role: "user", content: prompt))
                    var streamedThinking = ""
                    try await openRouter.streamChatCompletion(
                        messages: requestMessages,
                        model: selectedModel.openRouterSlug,
                        thinking: selectedModel.supportsThinking,
                        onChunk: { chunk in
                            messages[index].content += chunk
                            messages[index].isStreaming = true
                        },
                        onThinkingChunk: { chunk in
                            streamedThinking += chunk
                            let steps = LocalResponseSanitizer.thinkingSteps(from: streamedThinking)
                            messages[index].thinkingSteps = mergedThinking(existing: aiMsg.thinkingSteps, generated: steps)
                        },
                        onComplete: { _ in }
                    )
                    let parsed = LocalResponseSanitizer.parse(messages[index].content)
                    messages[index].content = parsed.content
                    if !parsed.thinkingSteps.isEmpty {
                        messages[index].thinkingSteps = mergedThinking(existing: messages[index].thinkingSteps, generated: parsed.thinkingSteps)
                    }
                }
                messages[index].isStreaming = false
                messages[index].timestamp = Date()
            } catch {
                messages[index].content = "Jag kunde inte köra kodagenten just nu.\n\n`\(error.localizedDescription)`"
                messages[index].isStreaming = false
            }
            isStreaming = false
        }
    }

    private func agentType(for mode: AgentMode, prompt: String) -> AgentType {
        switch mode {
        case .auto: return agentRouter.quickRoute(for: prompt)
        case .architect: return .architect
        case .coder: return .coder
        case .debug: return .debug
        case .plan: return .plan
        case .chat: return .chat
        }
    }

    private func codeSystemPrompt(for agent: AgentType, context: String) -> String {
        """
        \(SystemPrompts.forAgent(agent))

        IDE-arbetsflöde:
        - Behandla detta som ett aktivt kodprojekt och agera som en smart IDE/agent.
        - Läs repo-, branch-, build- och filkontexten nedan innan du svarar.
        - Svara med minsta användbara nästa steg: fix, diagnos, plan eller exakt kod.
        - Om du föreslår ändringar: ange filväg, exakt ändring, risk, och verifieringskommando/test.
        - För buggar/prestanda: prioritera rotorsak och konkret åtgärd över långa förklaringar.
        - Om GitHub saknar repo/token/data: säg det kort och ge nästa konkreta steg i UI:t.
        - Svara på svenska om användaren inte ber om annat språk.
        - Skriv aldrig rollnamn som User, Human eller Assistant.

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
        if excludingLastAssistant, history.last?.role == .assistant, history.last?.content.isEmpty == true {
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

    private func buildCodeContext(for agent: AgentType) async -> String {
        guard let repo = github.currentRepo else {
            return "GitHub: Inget repo valt i Ikarus Code."
        }

        let branch = github.selectedBranch ?? repo.selectedBranch ?? repo.defaultBranch
        var sections = [
            "GitHub repo: \(repo.fullName)",
            "Aktiv branch: \(branch)",
            "Vald agent: \(agent.displayName)",
            "Buildstatus: \(buildStatusSummary)"
        ]

        do {
            let files = try await github.listRepoFiles(ownerRepo: repo.fullName, branch: branch)
            let relevant = relevantFiles(from: files)
            if !relevant.isEmpty {
                sections.append("Relevanta filer:\n\(relevant.map { "- \($0)" }.joined(separator: "\n"))")
            }
        } catch {
            githubError = error.localizedDescription
            sections.append("GitHub-filkontext kunde inte hämtas: \(error.localizedDescription)")
        }

        return sections.joined(separator: "\n")
    }

    private func relevantFiles(from files: [String]) -> [String] {
        let preferredExtensions = ["swift", "md", "json", "yml", "yaml", "xcodeproj", "pbxproj"]
        let filtered = files
            .filter { path in
                let ext = (path as NSString).pathExtension.lowercased()
                return preferredExtensions.contains(ext) || path.localizedCaseInsensitiveContains("Package.swift")
            }
        return Array(filtered.prefix(40))
    }

    private func mergedThinking(existing: [Message.ThinkingStep]?, generated: [Message.ThinkingStep]) -> [Message.ThinkingStep]? {
        var seen = Set<String>()
        let merged = ((existing ?? []) + generated).filter { step in
            let key = step.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty, !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
        return merged.isEmpty ? nil : Array(merged.prefix(10))
    }

    private func refreshBuildStatus() {
        Task {
            buildStatus = await github.getBuildStatus()
            githubError = nil
        }
    }

    private func handleBuildStatusTap() {
        guard github.currentRepo != nil else {
            githubError = "Välj ett GitHub-repo först."
            withAnimation { showBuildStatus = true }
            return
        }

        Task {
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
