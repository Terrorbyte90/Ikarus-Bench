import Foundation

// MARK: - AgentPreferences
struct AgentPreferences {
    var verbosity: VerbosityLevel = .balanced // How detailed responses should be
    var responseStyle: ResponseStyle = .technical // Code-focused vs conversational
    var explorationDepth: ExplorationDepth = .moderate // How deeply to analyze
    var preferredAgents: [AgentType] = [] // User's preferred agent types
    var avoidedPatterns: [String] = [] // Code patterns user dislikes

    enum VerbosityLevel: String {
        case concise, balanced, detailed
    }

    enum ResponseStyle: String {
        case technical, conversational, minimal
    }

    enum ExplorationDepth: String {
        case shallow, moderate, deep
    }
}

// MARK: - AgentMetrics
struct AgentMetrics {
    let agentType: AgentType
    var successCount: Int = 0 // Tasks completed successfully
    var rejectionCount: Int = 0 // User rejected response
    var refinementCount: Int = 0 // User refined response
    var responseTime: [TimeInterval] = [] // Track response times
    var userSatisfaction: Double = 0.5 // 0.0-1.0 satisfaction score
    var lastUsed: Date = Date()
    var contextMatchScore: Double = 0.5 // How well this agent matches current context

    var performanceRating: Double {
        let totalFeedback = successCount + rejectionCount + refinementCount
        guard totalFeedback > 0 else { return 0.5 }

        let successRate = Double(successCount) / Double(totalFeedback)
        let avgResponseTime = responseTime.isEmpty ? 0 : responseTime.reduce(0, +) / Double(responseTime.count)
        let timeScore = max(0, 1.0 - (avgResponseTime / 10.0)) // Normalize to 0-1 range

        return (successRate * 0.7) + (timeScore * 0.3)
    }
}

// MARK: - LearningPattern
struct LearningPattern {
    let pattern: String // What behavior was learned
    let context: String // When/where it applies
    let effectiveness: Double // How effective (0.0-1.0)
    let learnedAt: Date
    var applicationCount: Int = 0

    var isStale: Bool {
        Date().timeIntervalSince(learnedAt) > (30 * 24 * 60 * 60) // 30 days
    }
}

// MARK: - AdaptiveAgentPersonality
@MainActor
final class AdaptiveAgentPersonality: ObservableObject {
    static let shared = AdaptiveAgentPersonality()

    @Published var agentMetrics: [AgentType: AgentMetrics] = [:]
    @Published var userPreferences: AgentPreferences = AgentPreferences()
    @Published var learnedPatterns: [LearningPattern] = []
    @Published var agentPersonality: String = "balanced"

    private let maxPatterns = 50
    private var sessionFeedback: [(AgentType, ConversationMessage.UserFeedback)] = []

    private init() {
        initializeMetrics()
    }

    // MARK: - Initialize metrics for all agent types
    private func initializeMetrics() {
        for agent in AgentType.allCases {
            agentMetrics[agent] = AgentMetrics(agentType: agent)
        }
    }

    // MARK: - Record agent performance
    func recordAgentResponse(
        agent: AgentType,
        responseTime: TimeInterval,
        feedback: ConversationMessage.UserFeedback
    ) {
        guard var metrics = agentMetrics[agent] else { return }

        metrics.responseTime.append(responseTime)
        metrics.lastUsed = Date()

        // Limit stored response times to last 20
        if metrics.responseTime.count > 20 {
            metrics.responseTime.removeFirst()
        }

        // Update based on feedback
        switch feedback {
        case .accepted:
            metrics.successCount += 1
            metrics.userSatisfaction = min(1.0, metrics.userSatisfaction + 0.1)
        case .rejected:
            metrics.rejectionCount += 1
            metrics.userSatisfaction = max(0.0, metrics.userSatisfaction - 0.15)
        case .refined(let suggestion):
            metrics.refinementCount += 1
            metrics.userSatisfaction = max(0.0, metrics.userSatisfaction - 0.05)
            recordLearning(from: suggestion, for: agent, context: "User refined response")
        case .ignored:
            metrics.userSatisfaction = max(0.0, metrics.userSatisfaction - 0.05)
        }

        agentMetrics[agent] = metrics
        sessionFeedback.append((agent, feedback))
        updatePersonality()
    }

    // MARK: - Learn from user refinements
    private func recordLearning(from refinement: String, for agent: AgentType, context: String) {
        let pattern = LearningPattern(
            pattern: refinement,
            context: context,
            effectiveness: 0.6, // Start with moderate effectiveness
            learnedAt: Date()
        )

        learnedPatterns.append(pattern)

        // Remove stale patterns
        learnedPatterns = learnedPatterns.filter { !$0.isStale }

        // Keep only most recent patterns
        if learnedPatterns.count > maxPatterns {
            learnedPatterns.sort { $0.learnedAt > $1.learnedAt }
            learnedPatterns = Array(learnedPatterns.prefix(maxPatterns))
        }
    }

    // MARK: - Suggest best agent based on learned patterns
    func selectOptimalAgent(for context: String) -> AgentType {
        // Score each agent based on metrics and context relevance
        var agentScores: [AgentType: Double] = [:]

        for (agentType, metrics) in agentMetrics {
            var score = metrics.performanceRating

            // Boost score if agent was recently successful
            if metrics.successCount > metrics.rejectionCount {
                score += 0.2
            }

            // Boost if agent matches current context keywords
            if contextMatchesAgent(context, agent: agentType) {
                score += 0.3
            }

            // Reduce score if not used recently (exploration)
            let timeSinceUse = Date().timeIntervalSince(metrics.lastUsed)
            if timeSinceUse > (7 * 24 * 60 * 60) { // 7 days
                score -= 0.15 // Encourage trying different agents
            }

            agentScores[agentType] = score
        }

        // Return agent with highest score
        return agentScores.max(by: { $0.value < $1.value })?.key ?? .coder
    }

    // MARK: - Context-aware agent selection
    private func contextMatchesAgent(_ context: String, agent: AgentType) -> Bool {
        let lower = context.lowercased()

        switch agent {
        case .coder:
            return lower.contains("implement") || lower.contains("code") || lower.contains("function")
        case .architect:
            return lower.contains("structure") || lower.contains("design") || lower.contains("architecture")
        case .debug:
            return lower.contains("fix") || lower.contains("bug") || lower.contains("error") || lower.contains("debug")
        case .plan:
            return lower.contains("plan") || lower.contains("outline") || lower.contains("steps")
        case .chat, .auto:
            return true // Generic agents match any context
        }
    }

    // MARK: - Adjust user preferences based on feedback
    func adjustPreferencesFromFeedback() {
        // Analyze session feedback to detect preferences
        var agentSuccessRates: [AgentType: (success: Int, total: Int)] = [:]

        for (agent, feedback) in sessionFeedback {
            let isSuccess: Bool
            if case .accepted = feedback {
                isSuccess = true
            } else {
                isSuccess = false
            }
            var stats = agentSuccessRates[agent] ?? (0, 0)
            stats.total += 1
            if isSuccess { stats.success += 1 }
            agentSuccessRates[agent] = stats
        }

        // Update preferred agents
        let sortedAgents = agentSuccessRates.sorted { a, b in
            let rateA = Double(a.value.success) / Double(a.value.total)
            let rateB = Double(b.value.success) / Double(b.value.total)
            return rateA > rateB
        }

        userPreferences.preferredAgents = sortedAgents.prefix(3).map { $0.key }

        // Detect verbosity preference
        let avgRefinementCount = sessionFeedback.filter {
            if case .refined = $0.1 { return true } else { return false }
        }.count

        if avgRefinementCount > sessionFeedback.count / 3 {
            userPreferences.verbosity = .concise // Many refinements = user wants shorter
        } else if avgRefinementCount == 0 {
            userPreferences.verbosity = .detailed // No refinements = satisfaction with detail
        }
    }

    // MARK: - Update personality description
    private func updatePersonality() {
        let satisfaction = userPreferences.preferredAgents.compactMap { agentMetrics[$0]?.userSatisfaction }.reduce(0, +) / Double(max(1, userPreferences.preferredAgents.count))

        let personality: String
        switch satisfaction {
        case 0.0..<0.3:
            personality = "🔍 Exploratory - Finding the right approach"
        case 0.3..<0.6:
            personality = "⚖️ Balanced - Learning preferences"
        case 0.6..<0.85:
            personality = "✨ Confident - Adapting to your style"
        default:
            personality = "🎯 Expert - Highly tuned to your needs"
        }

        agentPersonality = personality
    }

    // MARK: - Get agent recommendation with explanation
    func getAgentRecommendation(for task: String) -> (agent: AgentType, confidence: Double, reason: String) {
        let optimalAgent = selectOptimalAgent(for: task)
        let metrics = agentMetrics[optimalAgent] ?? AgentMetrics(agentType: optimalAgent)
        let confidence = min(1.0, metrics.performanceRating + 0.2)

        var reason = "Based on"
        if metrics.successCount > 2 {
            reason += " success history"
        } else if contextMatchesAgent(task, agent: optimalAgent) {
            reason += " task relevance"
        } else {
            reason += " learning patterns"
        }

        return (optimalAgent, confidence, reason)
    }
}
