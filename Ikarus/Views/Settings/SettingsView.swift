import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storage = StorageService.shared
    var onBack: (() -> Void)? = nil

    @State private var showingModelSelector = false
    @State private var modelSelectorTarget: ModelTarget = .chat
    @State private var showingCustomInstructions = false
    @State private var showingMemorySettings = false
    @State private var showingClearDataAlert = false
    @State private var showingCostTracking = false

    @State private var openRouterKey = ""
    @State private var tavilyKey = ""
    @State private var githubKey = ""
    @State private var elevenLabsKey = ""
    @State private var geminiKey = ""

    @State private var userSummary: String = ""
    @State private var isSummaryLoading: Bool = true

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    enum ModelTarget { case chat, code, discovery, image, video }

    var settings: AppSettings { storage.settings }

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    headerSection

                    // AI-generated user summary
                    userSummarySection

                    // Sections
            settingsSection("Utseende") { appearanceSection }
            settingsSection("Modeller") { modelsSection }
            settingsSection("API-nycklar") { apiKeysSection }
            settingsSection("Personalisering") { personalizationSection }
            settingsSection("Svar") { answerSection }
            settingsSection("Språk och röst") { languageVoiceSection }
            settingsSection("Integritet") { privacySection }
            settingsSection("Användning") { usageSection }
            settingsSection("Data") { dataSection }

                    // Version
                    Text("Ikarus 1.0")
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                        .padding(.top, 24)
                        .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            generateUserSummary()
        }
        .sheet(isPresented: $showingModelSelector) {
            ModelSelectorSheet(
                selectedModel: modelBindingForSheet,
                availableModels: modelsForCurrentTarget,
                showsThinkingToggle: modelSelectorTarget == .chat || modelSelectorTarget == .code
            )
        }
        .sheet(isPresented: $showingCustomInstructions) {
            CustomInstructionsSheet()
        }
        .sheet(isPresented: $showingMemorySettings) {
            MemorySettingsView()
        }
        .sheet(isPresented: $showingCostTracking) {
            CostTrackingView()
        }
        .alert("Rensa all data?", isPresented: $showingClearDataAlert) {
            Button("Rensa", role: .destructive) { storage.clearAllData() }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Alla trådar och inställningar återställs till standard.")
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 20) {
            ZStack {
                Text("Inställningar")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(textPrimary)
                    .frame(maxWidth: .infinity)

                HStack {
                    Button(action: {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    }) {
                        Image(systemName: onBack == nil ? "xmark" : "chevron.left")
                            .font(.system(size: onBack == nil ? 14 : 18, weight: .semibold))
                            .foregroundColor(textPrimary)
                            .frame(width: 32, height: 32)
                            .background(Color(hex: "E8E7E3"))
                            .clipShape(Circle())
                    }
                    Spacer()
                }
            }

            HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: "E0DED9"))
                    .frame(width: 52, height: 52)
                Text("T")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(Color(hex: "555555"))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Ted Svärd")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(textPrimary)
                Text("Ikarus-användare")
                    .font(.system(size: 14))
                    .foregroundColor(textFaint)
            }

            Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 4)
    }

    // MARK: - User Summary

    private var userSummarySection: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11))
                    .foregroundColor(teal)
                Text("AI-sammanfattning")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(textFaint)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            HStack(spacing: 0) {
                if isSummaryLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                            .tint(teal)
                        Text("Genererar din profil...")
                            .font(.system(size: 13))
                            .foregroundColor(textFaint)
                    }
                    .padding(16)
                } else {
                    Text(userSummary)
                        .font(.system(size: 13))
                        .foregroundColor(textPrimary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                }
                Spacer(minLength: 0)
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(
                        colors: [teal.opacity(0.08), teal.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(teal.opacity(0.15), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 8)
    }

    // MARK: - Appearance

    private var appearanceSection: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "paintbrush", iconColor: Color(hex: "7A5AF8"), title: "Tema") {
                ThemeToggle(theme: Binding(
                    get: { settings.theme },
                    set: { storage.updateTheme($0) }
                ))
                .frame(width: 200)
            }
        }
    }

    // MARK: - Models

    private var modelsSection: some View {
        VStack(spacing: 0) {
            ModelRow(
                title: "Chattmodell",
                subtitle: "Konversationer",
                currentModelName: modelName(settings.selectedModelId),
                badge: modelBadge(settings.selectedModelId),
                badgeColor: modelBadgeColor(settings.selectedModelId)
            ) {
                modelSelectorTarget = .chat
                showingModelSelector = true
            }
            Divider().padding(.leading, 16)
            ModelRow(
                title: "Kodmodell",
                subtitle: "Code-läge",
                currentModelName: modelName(settings.codeModelId),
                badge: modelBadge(settings.codeModelId),
                badgeColor: modelBadgeColor(settings.codeModelId)
            ) {
                modelSelectorTarget = .code
                showingModelSelector = true
            }
            Divider().padding(.leading, 16)
            ModelRow(
                title: "Discoverymodell",
                subtitle: "Nyheter via Tavily",
                currentModelName: modelName(settings.discoveryModelId ?? "qwen1.7b"),
                badge: modelBadge(settings.discoveryModelId ?? "qwen1.7b"),
                badgeColor: modelBadgeColor(settings.discoveryModelId ?? "qwen1.7b")
            ) {
                modelSelectorTarget = .discovery
                showingModelSelector = true
            }
            Divider().padding(.leading, 16)
            ModelRow(
                title: "Bildmodell",
                subtitle: "Bildgenerering",
                currentModelName: modelName(settings.imageGenModelId),
                badge: modelBadge(settings.imageGenModelId),
                badgeColor: modelBadgeColor(settings.imageGenModelId)
            ) {
                modelSelectorTarget = .image
                showingModelSelector = true
            }
            Divider().padding(.leading, 16)
            ModelRow(
                title: "Videomodell",
                subtitle: "Videogenerering",
                currentModelName: modelName(settings.videoGenModelId),
                badge: modelBadge(settings.videoGenModelId),
                badgeColor: modelBadgeColor(settings.videoGenModelId)
            ) {
                modelSelectorTarget = .video
                showingModelSelector = true
            }
        }
    }

    // MARK: - API Keys

    private var apiKeysSection: some View {
        VStack(spacing: 0) {
            APIKeyRow(provider: "OpenRouter",  icon: "sparkles",      iconColor: teal,                  keychainKey: "IKARUS_OPENROUTER_KEY", apiKey: $openRouterKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "Tavily",      icon: "magnifyingglass.circle", iconColor: Color(hex: "2A7A7F"), keychainKey: "IKARUS_TAVILY_KEY", apiKey: $tavilyKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "GitHub",      icon: "chevron.left.forwardslash.chevron.right", iconColor: Color(hex: "1A1A1A"), keychainKey: "IKARUS_GITHUB_TOKEN", apiKey: $githubKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "ElevenLabs",  icon: "waveform",      iconColor: Color(hex: "38686A"), keychainKey: "IKARUS_ELEVENLABS_KEY", apiKey: $elevenLabsKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "Gemini",      icon: "sparkle",       iconColor: Color(hex: "4285F4"), keychainKey: "IKARUS_GEMINI_KEY", apiKey: $geminiKey)
        }
    }

    // MARK: - Personalization

    private var personalizationSection: some View {
        VStack(spacing: 0) {
            settingsNavigationRow(
                icon: "person.text.rectangle",
                iconColor: Color(hex: "FF9F0A"),
                title: "Anpassade instruktioner",
                subtitle: settings.customInstructions.isEmpty ? "Inte inställt" : "Aktivt"
            ) {
                showingCustomInstructions = true
            }
            Divider().padding(.leading, 54)
            settingsNavigationRow(
                icon: "brain.head.profile",
                iconColor: Color(hex: "34C759"),
                title: "Minnen och kontext",
                subtitle: "\(settings.memories.count) minnen · \(settings.contextFile.count)/6000 tecken"
            ) {
                showingMemorySettings = true
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "clock.badge.checkmark", iconColor: Color(hex: "34C759"), title: "Automatiskt minne") {
                Toggle("", isOn: Binding(
                    get: { settings.memoryEnabled },
                    set: { storage.updateSetting(\.memoryEnabled, value: $0) }
                ))
                .labelsHidden()
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "magnifyingglass", iconColor: teal, title: "Minnessökning") {
                Toggle("", isOn: Binding(
                    get: { settings.memorySearchEnabled },
                    set: { storage.updateSetting(\.memorySearchEnabled, value: $0) }
                ))
                .labelsHidden()
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "wand.and.stars", iconColor: Color(hex: "7A5AF8"), title: "Prompt Intelligence") {
                Toggle("", isOn: Binding(
                    get: { settings.usesPromptIntelligence },
                    set: { storage.updateSetting(\.promptIntelligenceEnabled, value: Optional($0)) }
                ))
                .labelsHidden()
                .tint(teal)
            }
        }
    }

    // MARK: - Answer Style

    private var answerSection: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "text.alignleft", iconColor: Color(hex: "8E8E93"), title: "Svarsformat") {
                Picker("", selection: Binding(
                    get: { settings.answerFormat },
                    set: { storage.updateSetting(\.answerFormat, value: $0) }
                )) {
                    Text("Kortfattat").tag(AppSettings.AnswerFormat.concise)
                    Text("Detaljerat").tag(AppSettings.AnswerFormat.detailed)
                    Text("Strukturerat").tag(AppSettings.AnswerFormat.structured)
                }
                .pickerStyle(.menu)
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "ruler", iconColor: Color(hex: "8E8E93"), title: "Svarslängd") {
                Picker("", selection: Binding(
                    get: { settings.answerLength },
                    set: { storage.updateSetting(\.answerLength, value: $0) }
                )) {
                    Text("Kort").tag(AppSettings.AnswerLength.short)
                    Text("Medium").tag(AppSettings.AnswerLength.medium)
                    Text("Långt").tag(AppSettings.AnswerLength.long)
                }
                .pickerStyle(.menu)
                .tint(teal)
            }
        }
    }

    // MARK: - Language & Voice

    private var languageVoiceSection: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "globe", iconColor: teal, title: "Språk") {
                Picker("", selection: Binding(
                    get: { settings.language },
                    set: { storage.updateSetting(\.language, value: $0) }
                )) {
                    Text("Svenska").tag("sv")
                    Text("English").tag("en")
                    Text("System").tag("system")
                }
                .pickerStyle(.menu)
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "waveform", iconColor: Color(hex: "38686A"), title: "Röst") {
                Picker("", selection: Binding(
                    get: { settings.voiceId },
                    set: { storage.updateSetting(\.voiceId, value: $0) }
                )) {
                    Text("Standard").tag("elevenlabs-default")
                    Text("Mjuk").tag("elevenlabs-soft")
                    Text("Snabb").tag("elevenlabs-fast")
                }
                .pickerStyle(.menu)
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "map", iconColor: Color(hex: "34C759"), title: "Kartleverantör") {
                Picker("", selection: Binding(
                    get: { settings.mapProvider },
                    set: { storage.updateSetting(\.mapProvider, value: $0) }
                )) {
                    Text("Apple").tag(AppSettings.MapProvider.apple)
                    Text("Google").tag(AppSettings.MapProvider.google)
                }
                .pickerStyle(.menu)
                .tint(teal)
            }
        }
    }

    // MARK: - Privacy

    private var privacySection: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "theatermasks", iconColor: Color(hex: "5856D6"), title: "Inkognitoläge") {
                Toggle("", isOn: Binding(
                    get: { settings.incognitoMode },
                    set: { storage.updateSetting(\.incognitoMode, value: $0) }
                ))
                .labelsHidden()
                .tint(teal)
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "bell", iconColor: Color(hex: "FF9F0A"), title: "Notiser") {
                Toggle("", isOn: Binding(
                    get: { settings.pushNotifications },
                    set: { storage.updateSetting(\.pushNotifications, value: $0) }
                ))
                .labelsHidden()
                .tint(teal)
            }
        }
    }

    // MARK: - Usage

    private var usageSection: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "dollarsign.circle", iconColor: Color(hex: "34C759"), title: "Total kostnad") {
                Text(String(format: "$%.4f", settings.totalCost))
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(Color(hex: "8E8E93"))
            }
            Divider().padding(.leading, 54)
            settingsRow(icon: "calendar", iconColor: teal, title: "Denna månad") {
                let monthKey = monthKey()
                let cost = settings.monthlyCosts[monthKey] ?? 0.0
                Text(String(format: "$%.4f", cost))
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(Color(hex: "8E8E93"))
            }
            Divider().padding(.leading, 54)
            settingsNavigationRow(
                icon: "chart.bar",
                iconColor: Color(hex: "FF9F0A"),
                title: "Detaljerad kostnadsspårning",
                subtitle: "\(settings.totalMessages) meddelanden totalt"
            ) {
                showingCostTracking = true
            }
        }
    }

    // MARK: - Data

    private var dataSection: some View {
        VStack(spacing: 0) {
            DestructiveRowButton(
                icon: "trash",
                title: "Rensa all data",
                action: { showingClearDataAlert = true }
            )
        }
    }

    // MARK: - Helpers

    private func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(textFaint)
                .textCase(.uppercase)
                .tracking(0.5)
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 8)

            VStack(spacing: 0) {
                content()
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func settingsRow<Trailing: View>(
        icon: String,
        iconColor: Color,
        title: String,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundColor(iconColor)
            }
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func settingsNavigationRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        NavigationRowButton(
            icon: icon,
            iconColor: iconColor,
            title: title,
            subtitle: subtitle,
            textPrimary: textPrimary,
            textFaint: textFaint,
            action: action
        )
    }

    private func modelName(_ id: String) -> String {
        AIModel.model(by: id)?.name ?? id
    }

    private func modelBadge(_ id: String) -> String? {
        guard let model = AIModel.model(by: id) else { return nil }
        if model.mediaKind == "image" { return "IMAGE" }
        if model.mediaKind == "video" { return "VIDEO" }
        if model.isLocal { return "LOCAL" }
        if model.isMax { return "MAX" }
        if model.isPro { return "PRO" }
        return nil
    }

    private func modelBadgeColor(_ id: String) -> Color {
        guard let model = AIModel.model(by: id) else { return teal }
        if model.mediaKind != nil { return Color(hex: "7A5AF8") }
        if model.isLocal { return teal }
        if model.isMax { return Color(hex: "FF9F0A") }
        if model.isPro { return Color(hex: "7A5AF8") }
        return teal
    }

    private var modelBindingForSheet: Binding<AIModel> {
        Binding<AIModel>(
            get: {
                let modelId: String
                switch modelSelectorTarget {
                case .chat: modelId = settings.selectedModelId
                case .code: modelId = settings.codeModelId
                case .discovery: modelId = settings.discoveryModelId ?? "qwen1.7b"
                case .image: modelId = settings.imageGenModelId
                case .video: modelId = settings.videoGenModelId
                }
                return AIModel.model(by: modelId) ?? modelsForCurrentTarget[0]
            },
            set: { newModel in
                switch modelSelectorTarget {
                case .chat: storage.updateSetting(\.selectedModelId, value: newModel.id)
                case .code: storage.updateSetting(\.codeModelId, value: newModel.id)
                case .discovery: storage.updateSetting(\.discoveryModelId, value: Optional(newModel.id))
                case .image: storage.updateSetting(\.imageGenModelId, value: newModel.id)
                case .video: storage.updateSetting(\.videoGenModelId, value: newModel.id)
                }
            }
        )
    }

    private var modelsForCurrentTarget: [AIModel] {
        switch modelSelectorTarget {
        case .chat, .code, .discovery:
            return AIModel.allModels
        case .image:
            return AIModel.imageGenerationModels
        case .video:
            return AIModel.videoGenerationModels
        }
    }

    private func monthKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
    }

    // MARK: - AI User Summary

    private func generateUserSummary() {
        isSummaryLoading = true
        Task {
            let prompt = """
            Du är Ikarus personliga assistent. Skriv en kort, personlig sammanfattning (max 3 meningar på svenska) om användaren "Ted Svärd" som använder Ikarus – en AI-assistent för chatt, kodning, nyheter och media. Sammanfattningen ska vara varm, professionell och framåtblickande. Börja inte med "Hej" eller "Det här är". Skriv bara sammanfattningen.
            """

            do {
                let response = try await OpenRouterService.shared.chatCompletion(
                    messages: [
                        OpenRouterMessage(role: "system", content: "Du är Ikarus personliga assistent. Svara kort på svenska."),
                        OpenRouterMessage(role: "user", content: prompt)
                    ],
                    model: "gpt-oss-120b",
                    temperature: 0.7,
                    maxTokens: 200,
                    thinking: false
                )
                let text = response.choices.first?.message.content ?? ""
                await MainActor.run {
                    userSummary = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    isSummaryLoading = false
                }
            } catch {
                await MainActor.run {
                    userSummary = "Ted Svärd använder Ikarus för att chatta, koda, utforska nyheter och skapa media med AI. En nyfiken och tekniskt driven användare som vill ha smarta, snabba svar."
                    isSummaryLoading = false
                }
            }
        }
    }
}

// MARK: - DestructiveRowButton

private struct DestructiveRowButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    @State private var isPressed = false
    private let red = Color(hex: "FF3B30")

    var body: some View {
        Button(action: {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            action()
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(red.opacity(0.12))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundColor(red)
                }
                Text(title)
                    .font(.system(size: 15))
                    .foregroundColor(red)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.65), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - NavigationRowButton

private struct NavigationRowButton: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let textPrimary: Color
    let textFaint: Color
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundColor(iconColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(textFaint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - Custom Instructions Sheet

struct CustomInstructionsSheet: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var storage = StorageService.shared
    @State private var draft = ""
    @State private var profession = ""
    @FocusState private var instructionsFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Handle
                HStack {
                    Spacer()
                    Capsule()
                        .fill(Color(hex: "D1D1D6"))
                        .frame(width: 36, height: 4)
                    Spacer()
                }
                .padding(.top, 10)
                .padding(.bottom, 18)

                HStack {
                    Text("Anpassade instruktioner")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Spacer()
                    Button("Spara") {
                        storage.updateCustomInstructions(draft, profession: profession)
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(teal)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Yrke / roll")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(textFaint)
                        .textCase(.uppercase)
                        .tracking(0.5)
                        .padding(.horizontal, 20)

                    TextField("T.ex. iOS-utvecklare, designer...", text: $profession)
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.horizontal, 16)
                }
                .padding(.bottom, 16)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Instruktioner")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(textFaint)
                        .textCase(.uppercase)
                        .tracking(0.5)
                        .padding(.horizontal, 20)

                    TextEditor(text: $draft)
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                        .frame(height: 200)
                        .padding(10)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.horizontal, 16)
                        .focused($instructionsFocused)

                    Text("Beskriv hur Ikarus ska svara, vilken ton, vilket språk, eller vad du alltid vill att den ska veta om dig.")
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                        .padding(.horizontal, 20)
                }

                Spacer()
            }
        }
        .onAppear {
            draft = storage.settings.customInstructions
            profession = storage.settings.profession
        }
    }
}

#Preview {
    SettingsView()
}
