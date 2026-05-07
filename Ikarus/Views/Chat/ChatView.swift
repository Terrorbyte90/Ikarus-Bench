import SwiftUI

struct ChatView: View {
    @StateObject private var openRouterService = OpenRouterService.shared
    @StateObject private var storageService = StorageService.shared
    @StateObject private var costTracker = CostTrackerService.shared

    @State private var messages: [Message]
    @State private var currentThread: ConversationThread?
    @State private var currentCodeThread: ConversationThread?
    @State private var selectedModel: AIModel = AIModel.defaultModel
    @State private var showModelSelector = false
    @State private var showVoiceMode = false
    @State private var inputText = ""
    @State private var pendingAttachments: [Message.Attachment] = []
    @State private var isGenerating = false
    @State private var lastUsage: OpenRouterUsage?
    @State private var orbAppeared = false
    @State private var selectedMode: ChatSurfaceMode = .chat
    @State private var navigationScreen: ChatNavigationScreen = .chat
    @State private var showDiscover = false
    @FocusState private var inputFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        Group {
            switch navigationScreen {
            case .chat:
                chatSurface
            case .threads:
                ThreadListView(
                    onBack: { withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .chat } },
                    onSettings: { withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .settings } },
                    onNewThread: {
                        if selectedMode == .code {
                            currentCodeThread = nil
                        } else {
                            currentThread = nil
                            messages = []
                        }
                        withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .chat }
                    },
                    onSelectThread: { thread in
                        if thread.isCodeThread {
                            currentCodeThread = thread
                            selectedMode = .code
                        } else {
                            currentThread = thread
                            messages = thread.messages
                            selectedMode = .chat
                        }
                        withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .chat }
                    },
                    showsCodeThreads: selectedMode == .code
                )
                .transition(.move(edge: .leading).combined(with: .opacity))
            case .settings:
                SettingsView(onBack: { withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .chat } })
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showDiscover) {
            DiscoverView()
        }
        .sheet(isPresented: $showVoiceMode) {
            VoiceModeView(isActive: $showVoiceMode)
        }
        .onAppear {
            selectedModel = AIModel.model(by: storageService.settings.selectedModelId) ?? AIModel.defaultModel
            withAnimation(.easeOut(duration: 0.6)) {
                orbAppeared = true
            }
        }
        .onChange(of: selectedModel) { model in
            storageService.updateSetting(\.selectedModelId, value: model.id)
        }
    }

    private var chatSurface: some View {
        ZStack(alignment: .bottom) {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if selectedMode == .code {
                    CodeView(existingThread: currentCodeThread)
                        .id(currentCodeThread?.id ?? "new-code-thread")
                } else {
                    ZStack(alignment: .bottom) {
                        if messages.isEmpty {
                            emptyState
                            promptChips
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
                            showModelSelector: $showModelSelector,
                            showVoiceMode: $showVoiceMode,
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
            Button(action: { withAnimation(.easeOut(duration: 0.22)) { navigationScreen = .threads } }) {
                Text("S")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 34, height: 34)
                    .background(Color(hex: "F2F1EE"))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 0.5))
            }

            Spacer()

            HStack(spacing: 4) {
                modeButton(.chat, icon: "sparkles")
                modeButton(.code, icon: "rectangle.connected.to.line.below")
            }
            .padding(4)
            .background(Color(hex: "F0F0F0"))
            .clipShape(Capsule())

            Spacer()

            Button(action: { showDiscover = true }) {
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
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private func modeButton(_ mode: ChatSurfaceMode, icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectedMode = mode
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(selectedMode == mode ? teal : textMuted)
                .frame(width: 48, height: 30)
                .background(
                    Capsule()
                        .fill(selectedMode == mode ? Color.white : Color.clear)
                        .shadow(color: selectedMode == mode ? .black.opacity(0.08) : .clear, radius: 5, x: 0, y: 2)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty State (IkarusOrb)

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()

            IkarusProTitle()
                .opacity(orbAppeared ? 1 : 0)
                .scaleEffect(orbAppeared ? 1 : 0.96)

            Spacer()
            Spacer().frame(height: 110)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Prompt Chips (snabbförslag)

    private var promptChips: some View {
        VStack(spacing: 10) {
            promptChip("Vad är SwiftUI?")
            promptChip("Förklara skillnaden mellan struct och class")
            promptChip("Skriv en enkel HTTP-förfrågan i Swift")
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
            .onChange(of: messages.count) { _ in
                if let lastId = messages.last?.id {
                    withAnimation(.easeOut(duration: 0.3)) {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
            .onChange(of: messages.last?.content ?? "") { _ in
                if let lastId = messages.last?.id {
                    withAnimation(.linear(duration: 0.12)) {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Send

    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty || !pendingAttachments.isEmpty else { return }

        let outgoingAttachments = pendingAttachments
        let userMessage = Message(role: .user, content: inputText, attachments: outgoingAttachments.isEmpty ? nil : outgoingAttachments)
        messages.append(userMessage)
        let userInput = inputText
        inputText = ""
        pendingAttachments = []
        isGenerating = true
        hideKeyboard()

        let model = selectedModel

        Task {
            var assistantMessageId: String?
            do {
                let customInstructions = storageService.settings.customInstructions.trimmingCharacters(in: .whitespacesAndNewlines)
                let systemPrompt = SystemPrompts.chat(
                    customInstructions: chatPreferencePrompt(customInstructions),
                    profession: storageService.settings.profession
                )
                let assistantMessage = Message(role: .assistant, content: "", isStreaming: true, modelUsed: model.id)
                assistantMessageId = assistantMessage.id
                messages.append(assistantMessage)

                guard let messageIndex = messages.firstIndex(where: { $0.id == assistantMessage.id }) else {
                    isGenerating = false
                    return
                }

                var orMessages: [OpenRouterMessage] = []
                orMessages.append(OpenRouterMessage(role: "system", content: systemPrompt))
                for msg in messages.prefix(messages.count - 1) {
                    orMessages.append(OpenRouterMessage(role: msg.role.rawValue, content: msg.content))
                }

                var capturedUsage: OpenRouterUsage?
                if model.isLocal {
                    let localResponse = await LocalModelService.shared.streamResponseWithThinking(
                        prompt: localChatPrompt(
                            systemPrompt: systemPrompt,
                            userInput: promptWithAttachmentContext(userInput, attachments: outgoingAttachments)
                        ),
                        modelId: model.id,
                        onUpdate: { partial in
                            messages[messageIndex].content = partial.content
                            messages[messageIndex].thinkingSteps = partial.thinkingSteps.isEmpty ? nil : partial.thinkingSteps
                            messages[messageIndex].isStreaming = true
                        }
                    )
                    messages[messageIndex].content = localResponse.content
                    messages[messageIndex].thinkingSteps = localResponse.thinkingSteps.isEmpty ? nil : localResponse.thinkingSteps
                    messages[messageIndex].isStreaming = false
                } else {
                    var streamedThinking = ""
                    var streamedContent = ""
                    var pendingContent = ""
                    var lastContentFlush = Date.distantPast
                    var lastThinkingFlush = Date.distantPast
                    try await openRouterService.streamChatCompletion(
                        messages: orMessages,
                        model: model.openRouterSlug,
                        thinking: model.supportsThinking,
                        onChunk: { chunk in
                            pendingContent += chunk
                            let shouldFlush = Date().timeIntervalSince(lastContentFlush) > 0.055 || chunk.contains("\n")
                            guard shouldFlush else { return }
                            streamedContent += pendingContent
                            pendingContent = ""
                            lastContentFlush = Date()
                            messages[messageIndex].content = streamedContent
                            messages[messageIndex].isStreaming = true
                        },
                        onThinkingChunk: { chunk in
                            streamedThinking += chunk
                            let shouldFlush = Date().timeIntervalSince(lastThinkingFlush) > 0.12 || chunk.contains("\n")
                            guard shouldFlush else { return }
                            lastThinkingFlush = Date()
                            let steps = LocalResponseSanitizer.thinkingSteps(from: streamedThinking)
                            messages[messageIndex].thinkingSteps = steps.isEmpty ? nil : steps
                        },
                        onComplete: { usage in capturedUsage = usage }
                    )
                    if !pendingContent.isEmpty {
                        streamedContent += pendingContent
                        messages[messageIndex].content = streamedContent
                    }
                    let parsed = LocalResponseSanitizer.parse(messages[messageIndex].content)
                    messages[messageIndex].content = parsed.content
                    if !parsed.thinkingSteps.isEmpty {
                        messages[messageIndex].thinkingSteps = parsed.thinkingSteps
                    }
                }

                messages[messageIndex].isStreaming = false
                messages[messageIndex].timestamp = Date()

                if let usage = capturedUsage {
                    costTracker.addCost(model: model, inputTokens: usage.promptTokens, outputTokens: usage.completionTokens)
                }

                if !storageService.settings.incognitoMode {
                    if currentThread == nil {
                        currentThread = ConversationThread(title: String(userInput.prefix(50)), preview: userInput, messages: messages)
                        storageService.addThread(currentThread!)
                    } else {
                        currentThread?.messages = messages
                        storageService.updateThread(currentThread!)
                    }
                }
            } catch {
                if let assistantMessageId, let index = messages.firstIndex(where: { $0.id == assistantMessageId }) {
                    messages[index].content = "Jag kunde inte slutföra svaret just nu.\n\n`\(error.localizedDescription)`"
                    messages[index].isStreaming = false
                    messages[index].timestamp = Date()
                } else {
                    messages.append(Message(role: .assistant, content: "Jag kunde inte slutföra svaret just nu.\n\n`\(error.localizedDescription)`"))
                }
            }
            isGenerating = false
        }
    }

    private func promptWithAttachmentContext(_ prompt: String, attachments: [Message.Attachment]) -> String {
        guard !attachments.isEmpty else { return prompt }
        let names = attachments.map { "- \($0.fileName) (\($0.fileType.rawValue))" }.joined(separator: "\n")
        return "\(prompt)\n\nBilagor:\n\(names)"
    }

    private func chatPreferencePrompt(_ customInstructions: String) -> String? {
        var parts: [String] = []
        if !customInstructions.isEmpty {
            parts.append(customInstructions)
        }
        parts.append("Svarsformat: \(storageService.settings.answerFormat.promptLabel).")
        parts.append("Svarslängd: \(storageService.settings.answerLength.promptLabel).")
        if storageService.settings.language == "en" {
            parts.append("Använd engelska som standardspråk.")
        } else if storageService.settings.language == "sv" {
            parts.append("Använd svenska som standardspråk.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }

    private func localChatPrompt(systemPrompt: String, userInput: String) -> String {
        var history = messages
            .filter { $0.role == .user || $0.role == .assistant }
            .filter { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if history.last?.role == .user,
           history.last?.content.trimmingCharacters(in: .whitespacesAndNewlines) == userInput.trimmingCharacters(in: .whitespacesAndNewlines) {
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

private enum ChatSurfaceMode {
    case chat
    case code
}

private enum ChatNavigationScreen {
    case chat
    case threads
    case settings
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
        Message(role: .assistant, content: "Varsågod! 😊 Har du fler frågor om Swift är det bara att fråga.", modelUsed: "openai/gpt-4o"),
    ])
}
