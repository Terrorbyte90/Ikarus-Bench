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

    // Skyddar mot att flera autoExtract-anrop körs samtidigt
    private var extractionTask: Task<Void, Never>? = nil
    private var debounceTask: Task<Void, Never>? = nil
    private var cancellables = Set<AnyCancellable>()

    private init() {
        load()
    }

    // MARK: - CRUD
    func add(_ memory: AppMemory) {
        // Semantisk deduplication: avvisa om innehållet är för likt ett befintligt minne
        guard !isDuplicate(memory.content) else { return }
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
    /// Om savedContext finns används den; annars byggs en optimerad sträng från minnena.
    func contextString(limit: Int = 12) -> String {
        let stored = StorageService.shared.settings.contextFile
        if !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return stored
        }
        return optimizedContext(limit: limit)
    }

    /// Rankar minnen efter relevans för en given fråga.
    /// Tar hänsyn till: nyckelordsmatch, tidsfärskhet, användningsfrekvens och förtroende.
    /// Scoring-beräkningarna sker via en nonisolated hjälpfunktion för att inte blockera main thread.
    func relevantContext(for query: String, limit: Int = 8) -> String {
        let stored = StorageService.shared.settings.contextFile
        if !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return """
            En sparad kontext kommer här. Om något är relevant för användarens fråga, använd det. Om det inte är relevant behöver du inte bry dig.
            \(stored)
            """
        }

        guard !memories.isEmpty else { return "" }

        // Pass snapshot to nonisolated scorer to avoid blocking the main thread
        let snapshot = memories
        let ranked = Self.scoreMemories(snapshot, for: query, limit: limit)

        guard !ranked.isEmpty else { return "" }
        return "### Relevanta minnen\n" + ranked.map { "- [\($0.category.rawValue)] \($0.content)" }.joined(separator: "\n")
    }

    /// Nonisolated scoring helper — safe to call without holding the MainActor.
    private nonisolated static func scoreMemories(_ memories: [AppMemory], for query: String, limit: Int) -> [AppMemory] {
        // Tokenisera frågan – ord längre än 2 tecken
        let queryTokens = Set(query
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 })

        let now = Date()

        return memories
            .map { memory -> (AppMemory, Double) in
                let content = memory.content.lowercased()

                // Nyckelordsmatch: 3 poäng per träff, bonuspoäng om hela frasen matchar
                let keywordScore = queryTokens.reduce(0.0) { score, term in
                    score + (content.contains(term) ? 3.0 : 0.0)
                }
                let phraseBonus = content.contains(query.lowercased().prefix(30)) ? 2.0 : 0.0

                // Tidsfärskhet: nyare minnen viktas högre (exponentiell avklingning över 30 dagar)
                let ageDays = now.timeIntervalSince(memory.timestamp) / 86_400
                let recencyScore = exp(-ageDays / 30.0) * 5.0  // max 5 poäng för nytt minne

                // Senast använt: bonus om det använts nyligen
                let lastUsedScore: Double
                if let lastUsed = memory.lastUsed {
                    let daysSinceUsed = now.timeIntervalSince(lastUsed) / 86_400
                    lastUsedScore = exp(-daysSinceUsed / 7.0) * 3.0  // max 3 poäng för nyss använt
                } else {
                    lastUsedScore = 0.0
                }

                // Användningsfrekvens (logaritmisk för att undvika dominans)
                let usageScore = log(Double(memory.usageCount + 1)) * 2.0

                // Förtroende
                let confidenceScore = memory.confidence * 2.0

                let total = keywordScore + phraseBonus + recencyScore + lastUsedScore + usageScore + confidenceScore
                return (memory, total)
            }
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map(\.0)
    }

    /// Markerar ett minne som använt (ökar räknare).
    @discardableResult
    func markUsed(id: String) -> Bool {
        markUsed(ids: [id])
    }

    @discardableResult
    private func markUsed(ids: [String]) -> Bool {
        guard !ids.isEmpty else { return false }
        let idSet = Set(ids)
        var didUpdate = false
        for idx in memories.indices where idSet.contains(memories[idx].id) {
            memories[idx].usageCount += 1
            memories[idx].lastUsed = Date()
            didUpdate = true
        }
        if didUpdate { save() }
        return didUpdate
    }

    // MARK: - Auto-extraktion (körs efter AI-svar)
    /// Analyserar ett AI-svar och extraherar eventuella nya minnen.
    /// Skyddas mot race conditions via en seriell Task-kö och en 2-sekunders debounce
    /// för att förhindra att extraktion triggas vid varje tangentslag.
    func autoExtract(from assistantResponse: String, userMessage: String) async {
        guard StorageService.shared.settings.memoryEnabled else { return }

        // Debounce: cancel any pending debounce and restart the 2-second window
        debounceTask?.cancel()
        let debounce = Task { [weak self] in
            guard let self else { return }
            do {
                try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            } catch {
                return // Cancelled – a newer call will take over
            }
            // Avbryt eventuell pågående extraktion (undviker race conditions och duplicat)
            self.extractionTask?.cancel()
            let task = Task { [weak self] in
                guard let self else { return }
                await self.performExtraction(assistantResponse: assistantResponse, userMessage: userMessage)
            }
            self.extractionTask = task
            await task.value
        }
        debounceTask = debounce
        await debounce.value
    }

    private func performExtraction(assistantResponse: String, userMessage: String) async {
        guard !Task.isCancelled else { return }

        isExtracting = true
        defer { isExtracting = false }

        // Försök GPT-OSS-extraktion
        let extracted = await extractWithGPTOSS(userMessage: userMessage, assistantResponse: assistantResponse)

        guard !Task.isCancelled else { return }

        if !extracted.isEmpty {
            extracted.forEach { add($0) }
            return
        }

        // Fallback: mönstermatchning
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
        StorageService.shared.settings.memories = memories
        StorageService.shared.settings.savedContext = StorageService.clampedContext(optimizedContext(limit: 24))
        StorageService.shared.saveSettings()
    }

    private func load() {
        if !StorageService.shared.settings.memories.isEmpty {
            memories = StorageService.shared.settings.memories
        }
        if StorageService.shared.settings.savedContext?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true {
            StorageService.shared.settings.savedContext = StorageService.clampedContext(optimizedContext(limit: 24))
            StorageService.shared.saveSettings()
        }
    }

    private func optimizedContext(limit: Int) -> String {
        let now = Date()
        let sorted = memories.sorted {
            // Kombinerat score: användning + förtroende + tidsfärskhet
            let leftAge  = now.timeIntervalSince($0.timestamp) / 86_400
            let rightAge = now.timeIntervalSince($1.timestamp) / 86_400
            let leftScore  = Double($0.usageCount) * 2.0 + $0.confidence * 5.0 + exp(-leftAge / 60.0) * 3.0
            let rightScore = Double($1.usageCount) * 2.0 + $1.confidence * 5.0 + exp(-rightAge / 60.0) * 3.0
            return leftScore > rightScore
        }
        let lines = sorted.prefix(limit).map { "- [\($0.category.rawValue)] \($0.content)" }
        return StorageService.clampedContext(lines.joined(separator: "\n"))
    }

    // MARK: - Semantisk deduplication
    /// Returnerar true om ett minnets innehåll är semantiskt duplikat av ett befintligt.
    /// Strategi: normaliserat Jaccard-likhet på token-nivå (billig, ingen API-anrop).
    private func isDuplicate(_ newContent: String) -> Bool {
        let newTokens = tokenize(newContent)
        guard !newTokens.isEmpty else { return false }

        for existing in memories {
            let existingTokens = tokenize(existing.content)
            guard !existingTokens.isEmpty else { continue }

            let intersection = newTokens.intersection(existingTokens).count
            let union = newTokens.union(existingTokens).count
            let jaccard = Double(intersection) / Double(union)

            // Tröskelvärde 0.65: "gillar Python" och "föredrar Python" = ~0.5 (ej duplikat)
            // "Användaren gillar Python" och "Gillar Python" = ~0.75 (duplikat)
            if jaccard >= 0.65 {
                return true
            }
        }
        return false
    }

    /// Tokeniserar en sträng till en mängd meningsbärande ord.
    private func tokenize(_ text: String) -> Set<String> {
        let stopwords: Set<String> = ["och", "att", "är", "en", "ett", "det", "de", "som", "med",
                                       "för", "på", "av", "om", "men", "han", "hon", "den", "till",
                                       "the", "a", "an", "is", "in", "on", "at", "to", "of", "and"]
        return Set(
            text.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count > 2 && !stopwords.contains($0) }
        )
    }

    // MARK: - GPT-OSS extraktion
    private func extractWithGPTOSS(userMessage: String, assistantResponse: String) async -> [AppMemory] {
        guard OpenRouterService.shared.isConfigured else { return [] }
        guard !Task.isCancelled else { return [] }

        let prompt = """
        Extrahera bara långsiktiga, användbara minnen om användaren från detta. Spara aldrig tillfälliga kommandon, lösenord, API-nycklar eller vanlig chattbrus.
        Returnera strikt JSON-array:
        [{"memory":"Användaren heter Ted","category":"Faktum","confidence":0.9}]
        Tillåtna category: Yrke, Preferens, Projekt, Vana, Åsikt, Faktum, Övrigt.
        Returnera [] om inget bör sparas.

        Användare:
        \(userMessage)

        Assistent:
        \(assistantResponse.prefix(1200))
        """
        do {
            let response = try await OpenRouterService.shared.chatCompletion(
                messages: [
                    OpenRouterMessage(role: "system", content: SystemPrompts.memoryExtractor),
                    OpenRouterMessage(role: "user", content: prompt)
                ],
                model: "openai/gpt-oss-120b",
                temperature: 0.1,
                maxTokens: 450
            )
            let raw = response.choices.first?.message.content ?? ""
            return parseMemoryResponse(raw)
        } catch {
            return []
        }
    }

    private func parseMemoryResponse(_ raw: String) -> [AppMemory] {
        guard let start = raw.firstIndex(of: "["),
              let end = raw.lastIndex(of: "]"),
              start <= end else { return [] }
        let json = String(raw[start...end])
        guard let data = json.data(using: .utf8),
              let candidates = try? JSONDecoder().decode([MemoryCandidate].self, from: data) else { return [] }
        return candidates.compactMap { candidate in
            guard candidate.confidence >= 0.6 else { return nil }
            let category = MemoryCategory(rawValue: candidate.category) ?? .other
            return AppMemory(content: candidate.memory, category: category, source: .auto, confidence: candidate.confidence)
        }
    }
}
