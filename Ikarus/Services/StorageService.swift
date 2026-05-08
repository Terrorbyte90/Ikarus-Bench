import Foundation
import SwiftUI

@MainActor
class StorageService: ObservableObject {
    static let shared = StorageService()

    private let userDefaults = UserDefaults.standard
    private let settingsKey = "ikarus_settings"
    private let threadsKey = "ikarus_threads"
    private let memoriesKey = "ikarus_memories"

    @Published var settings: AppSettings = .default
    @Published var threads: [ConversationThread] = []
    @Published var memories: [MemoryItem] = []

    private init() {
        loadSettings()
        loadThreads()
        loadMemories()
    }

    // MARK: - Settings

    func loadSettings() {
        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
            normalizeSettings()
        } else {
            settings = .default
            saveSettings()
        }
    }

    func saveSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            userDefaults.set(encoded, forKey: settingsKey)
        }
    }

    func updateSetting<T>(_ keyPath: WritableKeyPath<AppSettings, T>, value: T) {
        settings[keyPath: keyPath] = value
        normalizeSettings()
        saveSettings()
    }

    private func normalizeSettings() {
        if !AIModel.imageGenerationModels.contains(where: { $0.id == settings.imageGenModelId }) {
            settings.imageGenModelId = AIModel.imageGenerationModels.first?.id ?? "google/gemini-3.1-flash-image-preview"
        }
        if !AIModel.videoGenerationModels.contains(where: { $0.id == settings.videoGenModelId }) {
            settings.videoGenModelId = AIModel.videoGenerationModels.first?.id ?? "google/veo-3.1-lite"
        }
        if settings.thinkingEnabledByModel == nil {
            settings.thinkingEnabledByModel = [:]
        }
        if settings.promptIntelligenceEnabled == nil {
            settings.promptIntelligenceEnabled = true
        }
        settings.savedContext = Self.clampedContext(settings.savedContext ?? "")
    }

    static func clampedContext(_ value: String, limit: Int = 6_000) -> String {
        let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count > limit else { return cleaned }
        return String(cleaned.prefix(limit)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func updateTheme(_ theme: AppSettings.AppTheme) {
        settings.theme = theme
        saveSettings()
    }

    func updateCustomInstructions(_ instructions: String, profession: String) {
        settings.customInstructions = instructions
        settings.profession = profession
        saveSettings()
    }

    func setThinkingEnabled(_ enabled: Bool, for model: AIModel) {
        var values = settings.thinkingEnabledByModel ?? [:]
        values[model.id] = model.supportsThinking ? enabled : false
        settings.thinkingEnabledByModel = values
        saveSettings()
    }

    func clearAllData() {
        threads.removeAll()
        memories.removeAll()
        settings = .default
        saveSettings()
        saveThreads()
        saveMemories()
    }

    // MARK: - Threads

    func loadThreads() {
        if let data = userDefaults.data(forKey: threadsKey),
           let decoded = try? JSONDecoder().decode([ConversationThread].self, from: data) {
            threads = decoded
        }
    }

    func saveThreads() {
        if let encoded = try? JSONEncoder().encode(threads) {
            userDefaults.set(encoded, forKey: threadsKey)
        }
    }

    func addThread(_ thread: ConversationThread) {
        threads.insert(thread, at: 0)
        saveThreads()
    }

    func updateThread(_ thread: ConversationThread) {
        if let index = threads.firstIndex(where: { $0.id == thread.id }) {
            threads[index] = thread
            saveThreads()
        }
    }

    func renameThread(_ thread: ConversationThread, title: String) {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let index = threads.firstIndex(where: { $0.id == thread.id }) else { return }
        threads[index].title = cleaned
        threads[index].timestamp = Date()
        saveThreads()
    }

    func deleteThread(_ thread: ConversationThread) {
        threads.removeAll { $0.id == thread.id }
        saveThreads()
    }

    // MARK: - Memories

    func loadMemories() {
        if let data = userDefaults.data(forKey: memoriesKey),
           let decoded = try? JSONDecoder().decode([MemoryItem].self, from: data) {
            memories = decoded
        }
    }

    func saveMemories() {
        if let encoded = try? JSONEncoder().encode(memories) {
            userDefaults.set(encoded, forKey: memoriesKey)
        }
    }

    func addMemory(_ item: MemoryItem) {
        memories.insert(item, at: 0)
        saveMemories()
    }

    func deleteMemory(_ item: MemoryItem) {
        memories.removeAll { $0.id == item.id }
        saveMemories()
    }

    func clearAllMemories() {
        memories.removeAll()
        saveMemories()
    }

    // MARK: - iCloud Sync

    func syncToiCloud() {
        saveSettings()
        saveThreads()
        saveMemories()
    }

    func syncFromiCloud() {
        loadSettings()
        loadThreads()
        loadMemories()
    }
}

struct MemoryItem: Identifiable, Codable {
    let id: String
    let category: String
    let content: String
    let date: Date

    init(id: String = UUID().uuidString, category: String, content: String, date: Date = Date()) {
        self.id = id
        self.category = category
        self.content = content
        self.date = date
    }
}
