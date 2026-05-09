import Foundation
import Combine

// MARK: - ChatSession
/// En komplett chatt-session med metadata, meddelanden och kostnadsspårning.
struct ChatSession: Identifiable, Codable {
    let id: String
    var title: String
    var messages: [Message]
    var modelSlug: String
    var createdAt: Date
    var updatedAt: Date
    var isPinned: Bool
    var tags: [String]
    var totalTokensUsed: Int
    var estimatedCost: Double       // USD

    // Beräknat
    var preview: String {
        messages.last(where: { $0.role == .assistant })?.content
            .prefix(120)
            .description ?? "Tom session"
    }

    var messageCount: Int { messages.count }

    var formattedCost: String {
        estimatedCost < 0.001
            ? "< $0.001"
            : String(format: "$%.4f", estimatedCost)
    }

    init(
        id: String = UUID().uuidString,
        title: String = "Ny chatt",
        messages: [Message] = [],
        modelSlug: String = "qwen/qwen3.6-plus",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isPinned: Bool = false,
        tags: [String] = [],
        totalTokensUsed: Int = 0,
        estimatedCost: Double = 0.0
    ) {
        self.id = id
        self.title = title
        self.messages = messages
        self.modelSlug = modelSlug
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isPinned = isPinned
        self.tags = tags
        self.totalTokensUsed = totalTokensUsed
        self.estimatedCost = estimatedCost
    }
}

// MARK: - SessionManager
/// Hanterar alla chat-sessioner: skapa, spara, ladda, radera och söka.
@MainActor
final class SessionManager: ObservableObject {
    static let shared = SessionManager()

    @Published private(set) var sessions: [ChatSession] = []
    @Published var activeSessionID: String? = nil

    private let storageKey = "ikarus_sessions_v2"
    private let maxSessions = 200

    var activeSession: ChatSession? {
        guard let id = activeSessionID else { return nil }
        return sessions.first { $0.id == id }
    }

    var pinnedSessions: [ChatSession] {
        sessions.filter { $0.isPinned }.sorted { $0.updatedAt > $1.updatedAt }
    }

    var recentSessions: [ChatSession] {
        sessions.filter { !$0.isPinned }.sorted { $0.updatedAt > $1.updatedAt }
    }

    // Statistik
    var totalCost: Double { sessions.reduce(0) { $0 + $1.estimatedCost } }
    var totalTokens: Int  { sessions.reduce(0) { $0 + $1.totalTokensUsed } }
    var totalMessages: Int { sessions.reduce(0) { $0 + $1.messageCount } }

    private init() { load() }

    // MARK: - CRUD
    @discardableResult
    func createSession(modelSlug: String = "qwen/qwen3.6-plus") -> ChatSession {
        let session = ChatSession(modelSlug: modelSlug)
        sessions.insert(session, at: 0)
        activeSessionID = session.id
        trimIfNeeded()
        save()
        return session
    }

    func update(sessionID: String, _ block: (inout ChatSession) -> Void) {
        guard let idx = sessions.firstIndex(where: { $0.id == sessionID }) else { return }
        block(&sessions[idx])
        sessions[idx].updatedAt = Date()
        // Flytta upp till topp om inte pinnad
        if !sessions[idx].isPinned {
            let updated = sessions.remove(at: idx)
            let insertAt = pinnedSessions.count
            sessions.insert(updated, at: min(insertAt, sessions.count))
        }
        save()
    }

    func appendMessage(_ message: Message, to sessionID: String) {
        update(sessionID: sessionID) { session in
            session.messages.append(message)
            // Auto-titel från första user-meddelandet
            if session.title == "Ny chatt",
               let first = session.messages.first(where: { $0.role == .user }) {
                session.title = String(first.content.prefix(48))
            }
        }
    }

    func updateCost(sessionID: String, tokens: Int, cost: Double) {
        update(sessionID: sessionID) { session in
            session.totalTokensUsed += tokens
            session.estimatedCost   += cost
        }
    }

    func togglePin(sessionID: String) {
        update(sessionID: sessionID) { $0.isPinned.toggle() }
    }

    func delete(sessionID: String) {
        sessions.removeAll { $0.id == sessionID }
        if activeSessionID == sessionID { activeSessionID = sessions.first?.id }
        save()
    }

    func deleteAll() {
        sessions.removeAll()
        activeSessionID = nil
        save()
    }

    // MARK: - Sökning
    func search(query: String) -> [ChatSession] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return sessions }
        let q = query.lowercased()
        return sessions.filter {
            $0.title.lowercased().contains(q) ||
            $0.messages.contains { $0.content.lowercased().contains(q) }
        }
    }

    // MARK: - Export
    func export(sessionID: String) -> String? {
        guard let session = sessions.first(where: { $0.id == sessionID }) else { return nil }
        var lines = ["# \(session.title)", "Model: \(session.modelSlug)", ""]
        for msg in session.messages {
            let role = msg.role == .user ? "Du" : "Ikarus"
            lines.append("**\(role):** \(msg.content)")
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Persistens
    private func save() {
        let snapshot = sessions
        let key = storageKey
        Task.detached(priority: .background) {
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: key)
            }
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([ChatSession].self, from: data) {
            sessions = decoded
            activeSessionID = decoded.first?.id
        }
    }

    private func trimIfNeeded() {
        // Remove oldest unpinned sessions until we're within the limit
        while sessions.count > maxSessions {
            let unpinnedIndices = sessions.indices.filter { !sessions[$0].isPinned }
            guard let last = unpinnedIndices.last else { break }
            sessions.remove(at: last)
        }
    }
}
