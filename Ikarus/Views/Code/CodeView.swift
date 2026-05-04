import SwiftUI

struct CodeView: View {
    @StateObject private var githubService = GitHubService.shared
    @StateObject private var openRouterService = OpenRouterService.shared
    @StateObject private var storageService = StorageService.shared
    @StateObject private var agentRouter = AgentRouter.shared
    
    @State private var selectedRepo: GitHubRepo?
    @State private var selectedBranch: String = ""
    @State private var branches: [String] = []
    @State private var showRepoSetup = false
    @State private var messages: [Message] = []
    @State private var inputText = ""
    @State private var isGenerating = false
    @State private var selectedAgent: AgentMode = .auto
    @State private var buildStatus: CodeThread.BuildStatus = .idle
    @State private var isPushed = false
    @State private var showPushDialog = false
    @State private var commitMessage = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Repo/branch selector
            repoHeader
            
            // Agent selector
            agentSelector
            
            // Messages list
            if messages.isEmpty {
                emptyState
            } else {
                messagesList
            }
            
            // Input bar
            codeInputBar
        }
        .background(Theme.background)
        .sheet(isPresented: $showRepoSetup) {
            repoSetupSheet
        }
        .alert("Push to GitHub", isPresented: $showPushDialog) {
            TextField("Commit message", text: $commitMessage)
            Button("Avbryt", role: .cancel) {}
            Button("Push") {
                pushToGitHub()
            }
        }
    }
    
    // MARK: - Repo Header
    
    private var repoHeader: some View {
        HStack {
            if let repo = selectedRepo {
                Button(action: { showRepoSetup = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "server.rack")
                            .foregroundColor(Theme.primary)
                        
                        Text(repo.fullName)
                            .font(.system(size: 14, weight: .medium))
                        
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10))
                            .foregroundColor(Theme.textMuted)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.chipBackground)
                    .clipShape(Capsule())
                }
                
                if !selectedBranch.isEmpty {
                    Text(selectedBranch)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textMuted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.chipBackground)
                        .clipShape(Capsule())
                }
            } else {
                Button(action: { showRepoSetup = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text("Välj repository")
                    }
                    .font(.system(size: 14))
                    .foregroundColor(Theme.primary)
                }
            }
            
            Spacer()
            
            // Build status
            buildStatusBadge
            
            // Push button
            if isPushed {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(Theme.success)
            } else if selectedRepo != nil {
                Button(action: { showPushDialog = true }) {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundColor(Theme.primary)
                }
            }
        }
        .padding(.horizontal, Theme.sideMargin)
        .padding(.vertical, 8)
    }
    
    private var buildStatusBadge: some View {
        Group {
            switch buildStatus {
            case .idle:
                EmptyView()
            case .building(let startTime):
                HStack(spacing: 4) {
                    ProgressView()
                        .scaleEffect(0.7)
                    Text("Bygger...")
                        .font(.system(size: 12))
                }
                .foregroundColor(Theme.primary)
            case .success(let lastBuild):
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Byggd")
                        .font(.system(size: 12))
                }
                .foregroundColor(Theme.success)
            case .failure(let errorCount, _):
                HStack(spacing: 4) {
                    Image(systemName: "xmark.circle.fill")
                    Text("Fel: \(errorCount)")
                        .font(.system(size: 12))
                }
                .foregroundColor(Theme.error)
            }
        }
    }
    
    // MARK: - Agent Selector
    
    private var agentSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AgentMode.allCases, id: \.self) { agent in
                    Button(action: { selectedAgent = agent }) {
                        HStack(spacing: 6) {
                            Image(systemName: agent.icon)
                                .font(.system(size: 14))
                            
                            Text(agent.rawValue)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(selectedAgent == agent ? Theme.primary : Theme.chipBackground)
                        )
                        .foregroundColor(selectedAgent == agent ? .white : Theme.textSecondary)
                    }
                }
            }
            .padding(.horizontal, Theme.sideMargin)
            .padding(.bottom, 8)
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.system(size: 48))
                .foregroundColor(Theme.primary)
            
            Text("Ikarus Code")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Välj en repository och börja koda med AI")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Messages List
    
    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .padding(.horizontal, Theme.sideMargin)
                            .id(message.id)
                    }
                }
                .padding(.vertical)
            }
            .onChange(of: messages.count) { _ in
                if let lastId = messages.last?.id {
                    withAnimation {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    // MARK: - Code Input Bar
    
    private var codeInputBar: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(spacing: 12) {
                Button(action: {}) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(Theme.textMuted)
                }
                
                TextField("Beskriv vad du vill bygga...", text: $inputText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont(size: 16))
                    .lineLimit(1...6)
                
                Button(action: sendCodeMessage) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(inputText.isEmpty ? Theme.textMuted : Theme.primary)
                }
                .disabled(inputText.isEmpty || isGenerating)
            }
            .padding(.horizontal, Theme.sideMargin)
            .padding(.vertical, 10)
            .background(Theme.cardBackground)
        }
    }
    
    // MARK: - Repo Setup Sheet
    
    private var repoSetupSheet: some View {
        NavigationView {
            List {
                Section("Välj repository") {
                    ForEach(githubService.repos) { repo in
                        Button(action: {
                            selectedRepo = repo
                            loadBranches(for: repo)
                        }) {
                            HStack {
                                Image(systemName: selectedRepo?.id == repo.id ? "checkmark.circle.fill" : "server.rack")
                                    .foregroundColor(selectedRepo?.id == repo.id ? Theme.primary : Theme.textMuted)
                                
                                VStack(alignment: .leading) {
                                    Text(repo.name)
                                        .font(.system(size: 15, weight: .medium))
                                    Text(repo.isPrivate ? "Privat" : "Publik")
                                        .font(.system(size: 12))
                                        .foregroundColor(Theme.textMuted)
                                }
                            }
                        }
                    }
                }
                
                if !branches.isEmpty {
                    Section("Välj branch") {
                        ForEach(branches, id: \.self) { branch in
                            Button(action: {
                                selectedBranch = branch
                                showRepoSetup = false
                            }) {
                                HStack {
                                    Image(systemName: selectedBranch == branch ? "checkmark.circle.fill" : "git.branch")
                                        .foregroundColor(selectedBranch == branch ? Theme.primary : Theme.textMuted)
                                    
                                    Text(branch)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Välj repository")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Stäng") {
                        showRepoSetup = false
                    }
                }
            }
            .onAppear {
                Task {
                    try? await githubService.fetchRepos()
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func loadBranches(for repo: GitHubRepo) {
        Task {
            branches = (try? await githubService.fetchBranches(for: repo)) ?? []
        }
    }
    
    private func sendCodeMessage() {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        let userMessage = Message(role: .user, content: inputText)
        messages.append(userMessage)
        
        let userInput = inputText
        inputText = ""
        isGenerating = true
        
        Task {
            do {
                let systemPrompt = agentRouter.getSystemPrompt(
                    for: selectedAgent,
                    repoName: selectedRepo?.fullName ?? "",
                    branch: selectedBranch
                )
                
                let assistantMessage = Message(role: .assistant, content: "")
                messages.append(assistantMessage)
                
                guard let messageIndex = messages.firstIndex(where: { $0.id == assistantMessage.id }) else {
                    isGenerating = false
                    return
                }
                
                var orMessages: [OpenRouterMessage] = []
                if !systemPrompt.isEmpty {
                    orMessages.append(OpenRouterMessage(role: "system", content: systemPrompt))
                }
                for msg in messages.prefix(messages.count - 1) {
                    orMessages.append(OpenRouterMessage(role: msg.role.rawValue, content: msg.content))
                }
                
                let modelId = agentRouter.getModelForMode(selectedAgent)
                let model = AIModel.allModels.first { $0.id == modelId } ?? AIModel.defaultModel
                
                try await openRouterService.streamChatCompletion(
                    messages: orMessages,
                    model: model.openRouterSlug,
                    thinking: model.supportsThinking,
                    onChunk: { chunk in
                        messages[messageIndex].content += chunk
                        messages[messageIndex].isStreaming = true
                    },
                    onComplete: { _ in }
                )
                
                messages[messageIndex].isStreaming = false
                messages[messageIndex].timestamp = Date()
                
            } catch {
                let errorMessage = Message(role: .assistant, content: "Fel: \(error.localizedDescription)")
                messages.append(errorMessage)
            }
            
            isGenerating = false
        }
    }
    
    private func pushToGitHub() {
        guard !commitMessage.isEmpty else { return }
        
        Task {
            do {
                try await githubService.commitAndPush(
                    message: commitMessage,
                    files: []
                )
                isPushed = true
            } catch {
                print("Push failed: \(error)")
            }
        }
    }
}

#Preview {
    CodeView()
}
