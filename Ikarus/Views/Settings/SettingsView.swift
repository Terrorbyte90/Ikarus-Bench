import SwiftUI

struct SettingsView: View {
    @StateObject private var storageService = StorageService.shared
    @StateObject private var costTracker = CostTrackerService.shared
    @StateObject private var keychainService = KeychainService.shared
    
    @State private var openRouterKey = ""
    @State private var tavilyKey = ""
    @State private var githubKey = ""
    @State private var elevenLabsKey = ""
    @State private var geminiKey = ""
    
    var body: some View {
        NavigationView {
            List {
                // API Keys Section
                apiKeysSection
                
                // Model Settings
                modelSettingsSection
                
                // Answer Preferences
                answerPreferencesSection
                
                // Memory Settings
                memorySettingsSection
                
                // Cost Tracking
                costTrackingSection
                
                // App Settings
                appSettingsSection
                
                // About
                aboutSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Inställningar")
        }
        .onAppear {
            loadApiKeys()
        }
    }
    
    // MARK: - API Keys Section
    
    private var apiKeysSection: some View {
        Section("API-nycklar") {
            secureField("OpenRouter API-nyckel", text: $openRouterKey) {
                keychainService.set(openRouterKey, for: "IKARUS_OPENROUTER_KEY")
            }
            
            secureField("Tavily API-nyckel", text: $tavilyKey) {
                keychainService.set(tavilyKey, for: "IKARUS_TAVILY_KEY")
            }
            
            secureField("GitHub Token", text: $githubKey) {
                keychainService.set(githubKey, for: "IKARUS_GITHUB_TOKEN")
            }
            
            secureField("ElevenLabs API-nyckel", text: $elevenLabsKey) {
                keychainService.set(elevenLabsKey, for: "IKARUS_ELEVENLABS_KEY")
            }
            
            secureField("Gemini API-nyckel", text: $geminiKey) {
                keychainService.set(geminiKey, for: "IKARUS_GEMINI_KEY")
            }
        }
    }
    
    private func secureField(_ title: String, text: Binding<String>, onSave: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
            
            Spacer()
            
            SecureField("", text: text)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 14))
                .frame(width: 150)
            
            Button(action: onSave) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Theme.success)
            }
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - Model Settings
    
    private var modelSettingsSection: some View {
        Section("Modeller") {
            modelPicker("Standardmodell", selectedModelId: $storageService.settings.selectedModelId)
            modelPicker("Kodmodell", selectedModelId: $storageService.settings.codeModelId)
        }
    }
    
    private func modelPicker(_ title: String, selectedModelId: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Picker("", selection: selectedModelId) {
                ForEach(AIModel.allModels) { model in
                    Text(model.name).tag(model.id)
                }
            }
            .pickerStyle(.menu)
        }
    }
    
    // MARK: - Answer Preferences
    
    private var answerPreferencesSection: some View {
        Section("Svar") {
            Picker("Svarslängd", selection: $storageService.settings.answerLength) {
                Text("Kort").tag(AppSettings.AnswerLength.short)
                Text("Medium").tag(AppSettings.AnswerLength.medium)
                Text("Lång").tag(AppSettings.AnswerLength.long)
            }
            
            Picker("Svarsformat", selection: $storageService.settings.answerFormat) {
                Text("Koncis").tag(AppSettings.AnswerFormat.concise)
                Text("Detaljerad").tag(AppSettings.AnswerFormat.detailed)
                Text("Strukturerad").tag(AppSettings.AnswerFormat.structured)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Anpassade instruktioner")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                
                TextEditor(text: $storageService.settings.customInstructions)
                    .frame(minHeight: 80)
                    .font(.system(size: 14))
                    .padding(8)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(.vertical, 4)
        }
    }
    
    // MARK: - Memory Settings
    
    private var memorySettingsSection: some View {
        Section("Minne") {
            Toggle("Aktivera minne", isOn: $storageService.settings.memoryEnabled)
            Toggle("Minnessökning", isOn: $storageService.settings.memorySearchEnabled)
        }
    }
    
    // MARK: - Cost Tracking
    
    private var costTrackingSection: some View {
        Section("Kostnadsspårning") {
            HStack {
                Text("Total kostnad")
                Spacer()
                Text("$\(String(format: "%.4f", costTracker.totalCost))")
                    .foregroundColor(Theme.primary)
                    .fontWeight(.semibold)
            }
            
            HStack {
                Text("Dagens kostnad")
                Spacer()
                Text("$\(String(format: "%.4f", todayCost))")
            }
            
            HStack {
                Text("Denna månad")
                Spacer()
                Text("$\(String(format: "%.4f", thisMonthCost))")
            }
            
            Button(action: {
                costTracker.resetCosts()
            }) {
                HStack {
                    Spacer()
                    Text("Återställ kostnader")
                        .foregroundColor(Theme.error)
                    Spacer()
                }
            }
        }
    }
    
    private var todayCost: Double {
        let today = formatDate(Date(), format: "yyyy-MM-dd")
        return costTracker.dailyCosts[today] ?? 0
    }
    
    private var thisMonthCost: Double {
        let month = formatDate(Date(), format: "yyyy-MM")
        return costTracker.monthlyCosts[month] ?? 0
    }
    
    private func formatDate(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "sv_SE")
        return formatter.string(from: date)
    }
    
    // MARK: - App Settings
    
    private var appSettingsSection: some View {
        Section("App") {
            Picker("Tema", selection: $storageService.settings.theme) {
                Text("System").tag(AppSettings.AppTheme.system)
                Text("Ljust").tag(AppSettings.AppTheme.light)
                Text("Mörkt").tag(AppSettings.AppTheme.dark)
            }
            
            Toggle("Inkognitoläge", isOn: $storageService.settings.incognitoMode)
            Toggle("Push-notiser", isOn: $storageService.settings.pushNotifications)
        }
    }
    
    // MARK: - About
    
    private var aboutSection: some View {
        Section("Om") {
            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Text("Byggd med")
                Spacer()
                Text("SwiftUI + OpenRouter")
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Load API Keys
    
    private func loadApiKeys() {
        openRouterKey = keychainService.get("IKARUS_OPENROUTER_KEY") ?? ""
        tavilyKey = keychainService.get("IKARUS_TAVILY_KEY") ?? ""
        githubKey = keychainService.get("IKARUS_GITHUB_TOKEN") ?? ""
        elevenLabsKey = keychainService.get("IKARUS_ELEVENLABS_KEY") ?? ""
        geminiKey = keychainService.get("IKARUS_GEMINI_KEY") ?? ""
    }
}

#Preview {
    SettingsView()
}
