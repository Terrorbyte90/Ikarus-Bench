import SwiftUI

struct SettingsView: View {
    @StateObject private var storage = StorageService.shared
    @State private var showingModelSelector = false
    @State private var modelSelectorTarget: ModelTarget = .chat
    @State private var showingCustomInstructions = false
    @State private var showingClearDataAlert = false

    // API keys (in-memory only — KeyChain integration later)
    @State private var openAIKey = ""
    @State private var anthropicKey = ""
    @State private var googleKey = ""
    @State private var perplexityKey = ""

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    enum ModelTarget { case chat, code, image, video }

    var settings: AppSettings { storage.settings }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    headerSection

                    // Sections
                    settingsSection("Utseende") { appearanceSection }
                    settingsSection("Modeller") { modelsSection }
                    settingsSection("API-nycklar") { apiKeysSection }
                    settingsSection("Personalisering") { personalizationSection }
                    settingsSection("Svar") { answerSection }
                    settingsSection("Integritet") { privacySection }
                    settingsSection("Användning") { usageSection }
                    settingsSection("Data") { dataSection }

                    // Version
                    Text("Ikarus 1.0  •  Byggd med ♥")
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                        .padding(.top, 24)
                        .padding(.bottom, 40)
                }
            }
        }
        .sheet(isPresented: $showingModelSelector) {
            ModelSelectorSheet(selectedModel: modelBindingForSheet)
        }
        .sheet(isPresented: $showingCustomInstructions) {
            CustomInstructionsSheet()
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
        HStack(spacing: 14) {
            // Avatar / orb
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "2A7A7F"), Color(hex: "1A5A5F")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                Text("ι")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Ikarus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(textPrimary)
                Text(settings.profession.isEmpty ? "Anpassa din AI-assistent" : settings.profession)
                    .font(.system(size: 13))
                    .foregroundColor(textMuted)
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 20)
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
            APIKeyRow(provider: "OpenAI",      icon: "sparkles",      iconColor: Color(hex: "10A37F"), apiKey: $openAIKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "Anthropic",   icon: "a.circle",      iconColor: Color(hex: "CC785C"), apiKey: $anthropicKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "Google AI",   icon: "g.circle",      iconColor: Color(hex: "4285F4"), apiKey: $googleKey)
            Divider().padding(.leading, 62)
            APIKeyRow(provider: "Perplexity",  icon: "magnifyingglass.circle", iconColor: teal,        apiKey: $perplexityKey)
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
            settingsRow(icon: "clock.badge.checkmark", iconColor: Color(hex: "34C759"), title: "Minne") {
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
            settingsRow(icon: "ruler", iconColor: Color(hex: "8E8E93"), title: "Svarsbutik") {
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
        }
    }

    // MARK: - Data

    private var dataSection: some View {
        VStack(spacing: 0) {
            Button(action: { showingClearDataAlert = true }) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(hex: "FF3B30").opacity(0.12))
                            .frame(width: 34, height: 34)
                        Image(systemName: "trash")
                            .font(.system(size: 15))
                            .foregroundColor(Color(hex: "FF3B30"))
                    }
                    Text("Rensa all data")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: "FF3B30"))
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
            }
            .buttonStyle(.plain)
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
                .padding(.top, 20)
                .padding(.bottom, 8)

            VStack(spacing: 0) {
                content()
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
        Button(action: action) {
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
    }

    private func modelName(_ id: String) -> String {
        AIModel.allModels.first { $0.id == id }?.name ?? id
    }

    private func modelBadge(_ id: String) -> String? {
        guard let model = AIModel.allModels.first(where: { $0.id == id }) else { return nil }
        if model.isLocal { return "LOCAL" }
        if model.isMax { return "MAX" }
        if model.isPro { return "PRO" }
        return nil
    }

    private func modelBadgeColor(_ id: String) -> Color {
        guard let model = AIModel.allModels.first(where: { $0.id == id }) else { return teal }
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
                case .image: modelId = settings.imageGenModelId
                case .video: modelId = settings.videoGenModelId
                }
                return AIModel.allModels.first { $0.id == modelId } ?? AIModel.allModels[0]
            },
            set: { newModel in
                switch modelSelectorTarget {
                case .chat: storage.updateSetting(\.selectedModelId, value: newModel.id)
                case .code: storage.updateSetting(\.codeModelId, value: newModel.id)
                case .image: storage.updateSetting(\.imageGenModelId, value: newModel.id)
                case .video: storage.updateSetting(\.videoGenModelId, value: newModel.id)
                }
            }
        )
    }

    private func monthKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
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
