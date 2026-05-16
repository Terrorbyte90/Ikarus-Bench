import Foundation

// MARK: - RateLimiter
// Token-bucket rate limiter for OpenRouter API calls.
// Prevents hammering the API during rapid user interactions.
//
// Requirements:
// 1. Actor-based for thread safety (Swift structured concurrency)
// 2. Max 10 requests per second (token bucket: 10 tokens, refill 10/sec)
// 3. Max 3 concurrent in-flight requests
// 4. func tryAcquire() async -> Bool     — waits up to 2s for a slot, returns false on timeout
// 5. func release()                      — decrements concurrent counter when request completes
// 6. func waitForSlot() async throws     — throws RateLimitError.timeout if no slot within 2s
// 7. Usage pattern:
//      guard await RateLimiter.shared.tryAcquire() else { throw RateLimitError.timeout }
//      defer { Task { await RateLimiter.shared.release() } }
//      // ... make API call
//
// TODO: Implement RateLimiter below. Replace this comment block with the full implementation.

enum RateLimitError: Error {
    case timeout
    case tooManyConcurrent
}

actor RateLimiter {
    static let shared = RateLimiter()

    // TODO: implement token bucket and concurrency tracking
}
