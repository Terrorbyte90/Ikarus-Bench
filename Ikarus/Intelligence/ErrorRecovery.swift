import Foundation

// MARK: - ErrorRecoveryStrategy
struct ErrorRecoveryStrategy {
    let error: String
    let fallbackModel: String
    let retryCount: Int
    let backoffMultiplier: Double
    let recoverySteps: [String]
}

// MARK: - ErrorRecoveryManager
@MainActor
final class ErrorRecoveryManager: ObservableObject {
    static let shared = ErrorRecoveryManager()

    @Published var lastError: String?
    @Published var recoveryInProgress = false
    var retryAttempts = 0
    private let maxRetries = 3

    private init() {}

    // MARK: - Handle API errors with recovery strategy
    func handleAPIError(_ error: Error, primaryModel: String) -> ErrorRecoveryStrategy {
        let errorDescription = error.localizedDescription.lowercased()

        // Determine fallback based on error type
        let fallbackModel = selectFallbackModel(primaryModel: primaryModel, errorType: errorDescription)

        let recoverySteps = getRecoverySteps(for: errorDescription)

        lastError = error.localizedDescription
        retryAttempts += 1

        return ErrorRecoveryStrategy(
            error: error.localizedDescription,
            fallbackModel: fallbackModel,
            retryCount: retryAttempts,
            backoffMultiplier: Double(pow(2.0, Double(retryAttempts))),
            recoverySteps: recoverySteps
        )
    }

    // MARK: - Select fallback model based on error
    private func selectFallbackModel(primaryModel: String, errorType: String) -> String {
        if errorType.contains("timeout") || errorType.contains("unavailable") {
            // Try local model if remote times out
            return "local-qwen"
        } else if errorType.contains("rate limit") {
            // Switch to different provider
            return "openai/gpt-oss-120b"
        } else if errorType.contains("auth") || errorType.contains("invalid") {
            // Try public model
            return "openai/gpt-oss-120b"
        }
        return "local-qwen" // Default fallback
    }

    // MARK: - Get recovery steps for user
    private func getRecoverySteps(for errorType: String) -> [String] {
        if errorType.contains("network") {
            return [
                "Kontrollera internet-anslutningen",
                "Vänta 30 sekunder",
                "Försök igen"
            ]
        } else if errorType.contains("timeout") {
            return [
                "OpenRouter svarar långsamt",
                "Försöker lokalt alternativ",
                "Använder snabbare modell"
            ]
        } else if errorType.contains("rate limit") {
            return [
                "API-gräns nådd",
                "Användar lokal modell istället",
                "Försök igen om 1 minut"
            ]
        } else if errorType.contains("auth") {
            return [
                "API-nyckel är ogiltig",
                "Kontrollera Settings",
                "Lägg in ny nyckel"
            ]
        }
        return [
            "Okänt fel uppstod",
            "Försöker återhämta",
            "Kontrollera loggar för detaljer"
        ]
    }

    // MARK: - Check if should retry
    func shouldRetry() -> Bool {
        retryAttempts < maxRetries
    }

    // MARK: - Calculate backoff wait time
    func backoffWaitTime() -> TimeInterval {
        let baseDelay = 1.0
        let multiplier = pow(2.0, Double(retryAttempts))
        return min(baseDelay * multiplier, 30.0) // Cap at 30 seconds
    }

    // MARK: - Reset retry counter
    func resetRetryCounter() {
        retryAttempts = 0
        lastError = nil
    }
}
