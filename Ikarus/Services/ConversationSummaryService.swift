import Foundation

// MARK: - ConversationSummaryService
// Summarises long conversations to reduce context window usage.
// Injects a compressed summary as a system message instead of sending full history.
//
// Requirements:
// 1. func shouldSummarize(_ session: ChatSession) -> Bool
//    — returns true if session has more than 50 messages
// 2. func summarize(_ session: ChatSession) async throws -> String
//    — calls OpenRouterService.chatCompletion with model "google/gemini-2.0-flash-lite-001"
//    — returns a summary ≤ 500 tokens suitable for injection as a system message
//    — prompt should ask for a concise third-person summary of what was discussed
// 3. func cachedSummary(for sessionID: String) -> String?
//    — returns cached summary if within 5-minute TTL, nil otherwise
// 4. Cache: in-memory Dictionary<String, (summary: String, timestamp: Date)>
// 5. class (not actor), @MainActor, access OpenRouterService.shared
//
// TODO: Implement ConversationSummaryService below.

@MainActor
class ConversationSummaryService {
    static let shared = ConversationSummaryService()

    private let summarizeThreshold = 50
    private let cacheTTL: TimeInterval = 300
    private let summaryModel = "google/gemini-2.0-flash-lite-001"

    // TODO: implement cache storage and all required methods
}
