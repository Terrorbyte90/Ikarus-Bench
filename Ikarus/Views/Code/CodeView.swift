import SwiftUI

// MARK: - CodeView
/// Ikarus Code — AI-assisterad kodutveckling med agent-routing och GitHub-integration.
struct CodeView: View {
    @StateObject private var storage   = StorageService.shared
    @StateObject private var router    = AgentRouter()

    @State private var selectedAgent: AgentMode = .auto
    @State private var inputText: String = ""
    @State private var messages: [Message] = []
    @State private var isStreaming: Bool = false
    @State private var showGitHubSetup: Bool = false
    @State private var activeRepo: GitHubRepo? = nil
    @State private var buildStatus: CodeThread.BuildStatus = .idle
    @State private var showBuildStatus: Bool = false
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
                // Navigation bar
                navBar

                // Build status (kollapsar om inaktiv)
                if showBuildStatus {
                    BuildStatusView(buildStatus: buildStatus, expanded: true)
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

                // Agent chips + input
                VStack(spacing: 0) {
                    AgentChipBar(selectedAgent: $selectedAgent) { agent in
                        // Auto-routing feedback
                    }
                    inputBar
                }
                .background(bg)
            }
        }
        .sheet(isPresented: $showGitHubSetup) {
            GitHubSetupSheet()
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: showBuildStatus)
    }

    // MARK: - Nav Bar
    private var navBar: some View {
        HStack(spacing: 12) {
            // Ikarus Code logga
            HStack(spacing: 6) {
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(teal)
                Text("Ikarus Code")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(textPrimary)
            }

            Spacer()

            // Repo-pill
            Button {
                showGitHubSetup = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: activeRepo == nil ? "plus.circle" : "arrow.branch")
                        .font(.system(size: 12))
                    Text(activeRepo?.name ?? "Anslut repo")
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundColor(activeRepo == nil ? textMuted : teal)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(activeRepo == nil ? Color(hex: "E8E7E3") : teal.opacity(0.10))
                )
            }
            .buttonStyle(.plain)

            // Byggestatus-toggle
            Button {
                withAnimation { showBuildStatus.toggle() }
            } label: {
                Image(systemName: buildStatusIcon)
                    .font(.system(size: 17))
                    .foregroundColor(buildStatusColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    // MARK: - Empty State
    private var emptyCodeState: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 20)

                // Orb
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [teal.opacity(0.25), teal.opacity(0.05), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 55
                            )
                        )
                        .frame(width: 110, height: 110)
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(teal)
                }

                VStack(spacing: 8) {
                    Text("Ikarus Code")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(textPrimary)
                    Text("AI-assisterad kodutveckling med\nautomatisk agent-routing.")
                        .font(.system(size: 14))
                        .foregroundColor(textMuted)
                        .multilineTextAlignment(.center)
                }

                // Snabbstartkort
                VStack(spacing: 10) {
                    quickStartCard(icon: "sparkles",          title: "AUTO",      subtitle: "Låt Ikarus välja agent",       color: teal)
                    quickStartCard(icon: "building.columns",  title: "ARCHITECT", subtitle: "Systemdesign & arkitektur",  color: Color(hex: "7A5AF8"))
                    quickStartCard(icon: "chevron.left.forwardslash.chevron.right", title: "CODER", subtitle: "Skriv och refaktorera kod", color: Color(hex: "34C759"))
                    quickStartCard(icon: "ant",                title: "DEBUG",     subtitle: "Hitta och fixa buggar",      color: Color(hex: "FF3B30"))
                    quickStartCard(icon: "list.bullet.clipboard", title: "PLAN",   subtitle: "Planera och strukturera",   color: Color(hex: "FF9F0A"))
                }
                .padding(.horizontal, 16)

                Spacer().frame(height: 20)
            }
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
            .onChange(of: messages.count) { _ in
                withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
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
        HStack(alignment: .bottom, spacing: 10) {
            // Textfält
            ZStack(alignment: .leading) {
                if inputText.isEmpty {
                    Text("Fråga \(selectedAgent.rawValue)...")
                        .font(.system(size: 15))
                        .foregroundColor(textFaint)
                        .padding(.leading, 4)
                }
                TextEditor(text: $inputText)
                    .font(.system(size: 15))
                    .foregroundColor(textPrimary)
                    .frame(minHeight: 36, maxHeight: 120)
                    .scrollContentBackground(.hidden)
                    .focused($inputFocused)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)

            // Send-knapp
            Button { sendMessage() } label: {
                Image(systemName: isStreaming ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(inputText.isEmpty && !isStreaming ? textFaint : teal)
            }
            .disabled(inputText.isEmpty && !isStreaming)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .padding(.bottom, 4)
    }

    // MARK: - Actions
    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let userMsg = Message(
            id: UUID().uuidString,
            role: .user,
            content: inputText,
            timestamp: Date()
        )
        withAnimation { messages.append(userMsg) }
        inputText = ""
        inputFocused = false
        isStreaming = true

        // Simulerar AI-svar — kopplas till OpenRouterService i produktion
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            let agentSlug = AgentType(rawValue: selectedAgent.rawValue.uppercased())?.defaultModelSlug ?? "qwen/qwen3.6-plus"
            let aiMsg = Message(
                id: UUID().uuidString,
                role: .assistant,
                content: "[\(selectedAgent.rawValue)] Svar kommer här via OpenRouter (\(agentSlug)).",
                timestamp: Date()
            )
            withAnimation { messages.append(aiMsg) }
            isStreaming = false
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

#Preview {
    CodeView()
}
