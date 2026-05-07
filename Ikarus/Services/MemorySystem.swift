import Foundation
import Combine

// MARK: - MemoryCategory
enum MemoryCategory: String, Codable, CaseIterable {
    case profession   = "Yrke"
    case preference   = "Preferens"
    case project      = "Projekt"
    case habit        = "Vana"
    case opinion      = "Åsikt"
    case fact         = "Faktum"
    case other        = "Övrigt"

    var icon: String {
        switch self {
        case .profession:  return "briefcase"
        case .preference:  return "heart"
        case .project:     return "folder"
        case .habit:       return "repeat"
        case .opinion:     return "bubble.left"
        case .fact:        return "info.circle"
        case .other:       return "tag"
        }
    }
}

// MARK: - AppMemory
struct AppMemory: Identifiable, Codable {
    let id: String
    var content: String
    var category: MemoryCategory
    var source: MemorySource
    var timestamp: Date
    var confidence: Double          // 0.0 – 1.0
    var usageCount: Int
    var lastUsed: Date?

    enum MemorySource: String, Codable {
        case auto       = "Auto"
        case manual     = "Manuell"
        case imported   = "Importerad"
    }

    init(
        id: String = UUID().uuidString,
        content: String,
        category: MemoryCategory = .other,
        source: MemorySource = .auto,
        timestamp: Date = Date(),
        confidence: Double = 1.0,
        usageCount: Int = 0,
        lastUsed: Date? = nil
    ) {
        self.id = id
        self.content = content
        self.category = category
        self.source = source
        self.timestamp = timestamp
        self.confidence = confidence
        self.usageCount = usageCount
        self.lastUsed = lastUsed
    }
}

// MARK: - MemorySystem
/// Hanterar lagring, hämtning och auto-extraktion av minnen från konversationer.
@MainActor
final class MemorySystem: ObservableObject {
    static let shared = MemorySystem()

    @Published private(set) var memories: [AppMemory] = []
    @Published private(set) var isExtracting: Bool = false

    private let storageKey = "ikarus_memories_v2"
    private var cancellables = Set<AnyCancellable>()

    private init() {
        load()
    }

    // MARK: - CRUD
    func add(_ memory: AppMemory) {
        // Undvik duplikat baserat på innehåll (fuzzy-match förenklas till exakt här)
        guard !memories.contains(where: { $0.content.lowercased() == memory.content.lowercased() }) else { return }
        memories.insert(memory, at: 0)
        save()
    }

    func update(_ memory: AppMemory) {
        if let idx = memories.firstIndex(where: { $0.id == memory.id }) {
            memories[idx] = memory
            save()
        }
    }

    func delete(id: String) {
        memories.removeAll { $0.id == id }
        save()
    }

    func deleteAll() {
        memories.removeAll()
        save()
    }

    // MARK: - Sökning
    func search(query: String) -> [AppMemory] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return memories }
        let q = query.lowercased()
        return memories.filter {
            $0.content.lowercased().contains(q) ||
            $0.category.rawValue.lowercased().contains(q)
        }
    }

    func memories(for category: MemoryCategory) -> [AppMemory] {
        memories.filter { $0.category == category }
    }

    // MARK: - Kontext-injektion
    /// Returnerar de mest relevanta minnena som systemkontext-sträng.
    func contextString(limit: Int = 12) -> String {
        let top = memories
            .sorted { $0.usageCount > $1.usageCount }
            .prefix(limit)
        guard !top.isEmpty else { return "" }
        let lines = top.map { "- [\($0.category.rawValue)] \($0.content)" }
        return "## Känd användarinfo\n" + lines.joined(separator: "\n")
    }

    func relevantContext(for query: String, limit: Int = 8) -> String {
        let q = Set(query
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 })

        let ranked = memories
            .map { memory -> (AppMemory, Int) in
                let content = memory.content.lowercased()
                let overlap = q.reduce(0) { score, term in
                    score + (content.contains(term) ? 3 : 0)
                }
                let recency = memory.lastUsed == nil ? 0 : 1
                return (memory, overlap + memory.usageCount + recency)
            }
            .sorted { lhs, rhs in
                if lhs.1 == rhs.1 { return lhs.0.timestamp > rhs.0.timestamp }
                return lhs.1 > rhs.1
            }
            .prefix(limit)
            .map(\.0)

        guard !ranked.isEmpty else { return "" }
        markUsed(ids: ranked.map(\.id))
        return "### Relevanta minnen\n" + ranked.map { "- [\($0.category.rawValue)] \($0.content)" }.joined(separator: "\n")
    }

    /// Markerar ett minne som använt (ökar räknare).
    func markUsed(id: String) {
        markUsed(ids: [id])
    }

    private func markUsed(ids: [String]) {
        guard !ids.isEmpty else { return }
        let idSet = Set(ids)
        var didUpdate = false
        for idx in memories.indices where idSet.contains(memories[idx].id) {
            memories[idx].usageCount += 1
            memories[idx].lastUsed = Date()
            didUpdate = true
        }
        if didUpdate {
            save()
        }
    }

    // MARK: - Auto-extraktion (körs efter AI-svar)
    /// Analyserar ett AI-svar och extraherar eventuella nya minnen.
    /// I produktion skickas detta till OpenRouter med ett extract-prompt.
    func autoExtract(from assistantResponse: String, userMessage: String) async {
        isExtracting = true
        defer { isExtracting = false }

        // Enkla heuristiker för demo — ersätts med LLM-extraktion i prod
        let triggers: [(pattern: String, category: MemoryCategory)] = [
            ("jobbar som",    .profession),
            ("arbetar med",   .profession),
            ("gillar",        .preference),
            ("föredrar",      .preference),
            ("mitt projekt",  .project),
            ("brukar",        .habit),
            ("tycker att",    .opinion),
            ("heter",         .fact),
            ("bor i",         .fact)
        ]

        let combined = userMessage.lowercased()
        for trigger in triggers {
            if combined.contains(trigger.pattern) {
                let memory = AppMemory(
                    content: userMessage,
                    category: trigger.category,
                    source: .auto,
                    confidence: 0.75
                )
                add(memory)
                break
            }
        }
    }

    // MARK: - Persistens
    private func save() {
        if let data = try? JSONEncoder().encode(memories) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([AppMemory].self, from: data) {
            memories = decoded
        }
    }
}
