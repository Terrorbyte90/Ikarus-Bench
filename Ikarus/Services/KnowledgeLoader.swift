import Foundation
import Combine

// MARK: - KnowledgeDocument
/// Ett kunskapsdokument som kan bäddas in i systemkontexten.
struct KnowledgeDocument: Identifiable, Codable {
    let id: String
    var title: String
    var content: String
    var source: KnowledgeSource
    var addedAt: Date
    var tokenEstimate: Int
    var isActive: Bool              // Inkluderas i kontext om true

    enum KnowledgeSource: String, Codable {
        case file       = "Fil"
        case url        = "URL"
        case manual     = "Manuell"
        case github     = "GitHub"
        case paste      = "Inklistrat"
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        content: String,
        source: KnowledgeSource = .manual,
        addedAt: Date = Date(),
        isActive: Bool = true
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.source = source
        self.addedAt = addedAt
        self.tokenEstimate = KnowledgeLoader.estimateTokens(content)
        self.isActive = isActive
    }

    var truncatedPreview: String {
        String(content.prefix(200)) + (content.count > 200 ? "..." : "")
    }
}

// MARK: - KnowledgeLoader
/// Hanterar kunskapsbasen: laddning, sökning och kontext-injektion.
@MainActor
final class KnowledgeLoader: ObservableObject {
    static let shared = KnowledgeLoader()

    @Published private(set) var documents: [KnowledgeDocument] = []
    @Published private(set) var isLoading: Bool = false
    @Published var loadError: String? = nil

    private let storageKey = "ikarus_knowledge_v1"
    private let maxContextTokens = 8_000

    var activeDocuments: [KnowledgeDocument] {
        documents.filter { $0.isActive }
    }

    var totalTokens: Int {
        activeDocuments.reduce(0) { $0 + $1.tokenEstimate }
    }

    var isOverLimit: Bool { totalTokens > maxContextTokens }

    private init() { load() }

    // MARK: - Lägg till dokument
    func add(_ doc: KnowledgeDocument) {
        documents.insert(doc, at: 0)
        save()
    }

    /// Laddar text direkt (t.ex. från pasteboard eller textruta).
    func addText(_ text: String, title: String, source: KnowledgeDocument.KnowledgeSource = .manual) {
        let doc = KnowledgeDocument(title: title, content: text, source: source)
        add(doc)
    }

    /// Laddar en URL och extraherar textinnehåll.
    func loadURL(_ urlString: String) async {
        guard let url = URL(string: urlString) else {
            loadError = "Ogiltig URL"
            return
        }
        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let raw = String(data: data, encoding: .utf8) ?? ""
            // Enkel HTML-strip (i prod: SwiftSoup)
            let stripped = raw
                .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
                .components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty }
                .joined(separator: " ")

            let doc = KnowledgeDocument(
                title: url.host ?? urlString,
                content: stripped,
                source: .url
            )
            add(doc)
        } catch {
            loadError = "Kunde inte ladda URL: \(error.localizedDescription)"
        }
    }

    // MARK: - CRUD
    func toggleActive(id: String) {
        if let idx = documents.firstIndex(where: { $0.id == id }) {
            documents[idx].isActive.toggle()
            save()
        }
    }

    func delete(id: String) {
        documents.removeAll { $0.id == id }
        save()
    }

    func deleteAll() {
        documents.removeAll()
        save()
    }

    // MARK: - Kontext-sträng
    /// Returnerar aktiva dokument som systemkontext, avkortar om token-budget överskrids.
    func contextString() -> String {
        var result = ""
        var usedTokens = 0

        for doc in activeDocuments.sorted(by: { $0.addedAt > $1.addedAt }) {
            if usedTokens + doc.tokenEstimate > maxContextTokens { break }
            result += "\n\n## \(doc.title)\n\(doc.content)"
            usedTokens += doc.tokenEstimate
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Sökning
    func search(query: String) -> [KnowledgeDocument] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return documents }
        let q = query.lowercased()
        return documents.filter {
            $0.title.lowercased().contains(q) ||
            $0.content.lowercased().contains(q)
        }
    }

    // MARK: - Token-estimat (4 tecken ≈ 1 token)
    nonisolated static func estimateTokens(_ text: String) -> Int {
        max(1, text.count / 4)
    }

    // MARK: - Persistens
    private func save() {
        if let data = try? JSONEncoder().encode(documents) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([KnowledgeDocument].self, from: data) {
            documents = decoded
        }
    }
}
