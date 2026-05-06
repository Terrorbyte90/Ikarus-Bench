import SwiftUI

struct ChatView: View {
    @StateObject private var openRouterService = OpenRouterService.shared
    @StateObject private var storageService = StorageService.shared
    @StateObject private var costTracker = CostTrackerService.shared
    @StateObject private var agentRouter = AgentRouter.shared

    @State private var messages: [Message]
    @State private var currentThread: Thread?
    @State private var selectedModel: AIModel = AIModel.defaultModel
    @State private var showModelSelector = false
    @State private var showVoiceMode = false
    @State private var inputText = ""
    @State private var isGenerating = false
    @State private var lastUsage: OpenRouterUsage?
    @State private var orbAppeared = false

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")

    var body: some View {
        ZStack(alignment: .bottom) {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                if messages.isEmpty {
                    emptyState
                } else {
                    messagesList
                }
            }

            // Floating input bar
            VStack(spacing: 0) {
                Spacer()
                ChatInputBar(
                    text: $inputText,
                    selectedModel: $selectedModel,
                    isGenerating: isGenerating,
                    showModelSelector: $showModelSelector,
                    showVoiceMode: $showVoiceMode,
                    onSend: sendMessage
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showVoiceMode) {
            VoiceModeView(isActive: $showVoiceMode)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                orbAppeared = true
            }
        }
    }

    // MARK: - Empty State (IkarusOrb)

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()

            IkarusOrb()
                .opacity(orbAppeared ? 1 : 0)
                .scaleEffect(orbAppeared ? 1 : 0.85)

            Spacer()
            // bottom padding for input bar
            Spacer().frame(height: 110)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                .padding(.bottom, 120) // space for floating input bar
            }
            .onChange(of: messages.count) { _ in
                if let lastId = messages.last?.id {
                    withAnimation(.easeOut(duration: 0.3)) {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Send

    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        let userMessage = Message(role: .user, content: inputText)
        messages.append(userMessage)
        let userInput = inputText
        inputText = ""
        isGenerating = true

        let agentMode = agentRouter.quickRoute(for: userInput)
        let modelId = agentMode.defaultModelSlug
        let model = AIModel.allModels.first { $0.id == modelId } ?? AIModel.defaultModel
        selectedModel = model

        Task {
            do {
                let systemPrompt = agentMode.systemPrompt
                let assistantMessage = Message(role: .assistant, content: "", modelUsed: model.id)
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

                var capturedUsage: OpenRouterUsage?
                try await openRouterService.streamChatCompletion(
                    messages: orMessages,
                    model: model.openRouterSlug,
                    thinking: model.supportsThinking,
                    onChunk: { chunk in
                        messages[messageIndex].content += chunk
                        messages[messageIndex].isStreaming = true
                    },
                    onComplete: { usage in capturedUsage = usage }
                )

                messages[messageIndex].isStreaming = false
                messages[messageIndex].timestamp = Date()

                if let usage = capturedUsage {
                    costTracker.addCost(model: model, inputTokens: usage.promptTokens, outputTokens: usage.completionTokens)
                }

                if currentThread == nil {
                    currentThread = Thread(title: String(userInput.prefix(50)), preview: userInput, messages: messages) // Test
                    storageService.addThread(currentThread!)
                } else {
                    currentThread?.messages = messages
                    storageService.updateThread(currentThread!)
                }
            } catch {
                messages.append(Message(role: .assistant, content: "Fel: \(error.localizedDescription)"))
            }
            isGenerating = false
        }
    }
}

// MARK: - Init

extension ChatView {
    init(previewMessages: [Message] = []) {
        _messages = State(initialValue: previewMessages)
        _currentThread = State(initialValue: nil)
    }

    init(existingThread: Thread) {
        _messages = State(initialValue: existingThread.messages)
        _currentThread = State(initialValue: existingThread)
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
