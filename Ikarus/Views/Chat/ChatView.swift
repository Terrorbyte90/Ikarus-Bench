import SwiftUI

struct ChatView: View {
    @StateObject private var openRouterService = OpenRouterService.shared
    @StateObject private var storageService = StorageService.shared
    @StateObject private var costTracker = CostTrackerService.shared
    @StateObject private var agentRouter = AgentRouter.shared
    
    @State private var messages: [Message] = []
    @State private var currentThread: Thread?
    @State private var isCodeMode = false
    @State private var selectedModel: AIModel = AIModel.defaultModel
    @State private var showModelSelector = false
    @State private var showVoiceMode = false
    @State private var inputText = ""
    @State private var isGenerating = false
    @State private var lastUsage: OpenRouterUsage?
    
    var body: some View {
        VStack(spacing: 0) {
            // Mode toggle
            modeToggle
            
            // Messages list
            if messages.isEmpty {
                emptyState
            } else {
                messagesList
            }
            
            // Input bar
            ChatInputBar(
                text: $inputText,
                selectedModel: $selectedModel,
                isGenerating: isGenerating,
                showModelSelector: $showModelSelector,
                showVoiceMode: $showVoiceMode,
                onSend: sendMessage
            )
        }
        .background(Theme.background)
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(selectedModel: $selectedModel)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showVoiceMode) {
            VoiceModeView()
        }
    }
    
    // MARK: - Mode Toggle
    
    private var modeToggle: some View {
        HStack {
            Spacer()
            
            Capsule()
                .fill(Theme.inputBackground)
                .frame(width: 200, height: 32)
                .overlay(
                    HStack(spacing: 0) {
                        Button(action: { isCodeMode = false }) {
                            Text("Chat")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(isCodeMode ? .primary : .white)
                                .frame(maxWidth: .infinity)
                        }
                        .background(
                            Capsule()
                                .fill(isCodeMode ? Color.clear : Theme.primary)
                        )
                        
                        Button(action: { isCodeMode = true }) {
                            Text("Ikarus Code")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(isCodeMode ? .white : .primary)
                                .frame(maxWidth: .infinity)
                        }
                        .background(
                            Capsule()
                                .fill(isCodeMode ? Theme.primary : Color.clear)
                        )
                    }
                    .padding(2)
                )
            
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(Theme.primary)
            
            Text("Vad kan jag hjälpa dig med?")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Ställ en fråga eller välj en modell nedan")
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
    
    // MARK: - Actions
    
    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        let userMessage = Message(role: .user, content: inputText)
        messages.append(userMessage)
        
        let userInput = inputText
        inputText = ""
        isGenerating = true
        
        // Route to appropriate agent
        let agentMode = agentRouter.routeMessage(userInput)
        let modelId = agentRouter.getModelForMode(agentMode)
        
        // Find the model
        let model = AIModel.allModels.first { $0.id == modelId } ?? AIModel.defaultModel
        selectedModel = model
        
        Task {
            do {
                let systemPrompt = agentRouter.getSystemPrompt(
                    for: agentMode,
                    repoName: "",
                    branch: ""
                )
                
                // Create assistant message
                let assistantMessage = Message(
                    role: .assistant,
                    content: "",
                    modelUsed: model.id
                )
                messages.append(assistantMessage)
                
                guard let messageIndex = messages.firstIndex(where: { $0.id == assistantMessage.id }) else {
                    isGenerating = false
                    return
                }
                
                // Convert messages to OpenRouter format
                var orMessages: [OpenRouterMessage] = []
                if !systemPrompt.isEmpty {
                    orMessages.append(OpenRouterMessage(role: "system", content: systemPrompt))
                }
                for msg in messages.prefix(messages.count - 1) {
                    orMessages.append(OpenRouterMessage(
                        role: msg.role.rawValue,
                        content: msg.content
                    ))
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
                    onComplete: { usage in
                        capturedUsage = usage
                    }
                )
                
                messages[messageIndex].isStreaming = false
                messages[messageIndex].timestamp = Date()
                
                // Track cost
                if let usage = capturedUsage {
                    costTracker.addCost(
                        model: model,
                        inputTokens: usage.promptTokens,
                        outputTokens: usage.completionTokens
                    )
                }
                
                // Save thread
                if currentThread == nil {
                    currentThread = Thread(
                        title: String(userInput.prefix(50)),
                        messages: messages
                    )
                    storageService.addThread(currentThread!)
                } else {
                    currentThread?.messages = messages
                    storageService.updateThread(currentThread!)
                }
                
            } catch {
                let errorMessage = Message(
                    role: .assistant,
                    content: "Fel: \(error.localizedDescription)"
                )
                messages.append(errorMessage)
            }
            
            isGenerating = false
        }
    }
}

#Preview {
    ChatView()
}
