import Foundation
import SwiftUI

// MARK: - TokenBudgetManager
// Manages per-session token budgets with persistent storage and alerts.
//
// Requirements:
// 1. Track remaining token budget per session (default: 10_000 tokens)
// 2. func consume(tokens: Int, sessionID: String) -> Bool  — returns false if budget exceeded
// 3. func remaining(for sessionID: String) -> Int          — returns remaining tokens
// 4. func reset(sessionID: String)                         — resets session to defaultBudget
// 5. func resetAll()                                       — resets all sessions
// 6. Persist budgets to UserDefaults under key "ikarus_token_budgets"
// 7. @MainActor ObservableObject singleton
// 8. @Published var exceededSessions: Set<String>          — sessions that have hit 0
//
// TODO: Implement TokenBudgetManager below. Replace this comment block with the full implementation.

@MainActor
class TokenBudgetManager: ObservableObject {
    static let shared = TokenBudgetManager()

    let defaultBudget = 10_000
    private let storageKey = "ikarus_token_budgets"

    // TODO: implement all required properties and methods
}
