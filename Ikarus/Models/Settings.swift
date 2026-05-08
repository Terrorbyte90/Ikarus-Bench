import SwiftUI

struct AppSettings: Codable {
    var selectedModelId: String
    var codeModelId: String
    var discoveryModelId: String?
    var imageGenModelId: String
    var videoGenModelId: String
    var thinkingEnabledByModel: [String: Bool]?
    var theme: AppTheme
    var language: String
    var voiceId: String
    var incognitoMode: Bool
    var pushNotifications: Bool
    var mapProvider: MapProvider
    var memoryEnabled: Bool
    var memorySearchEnabled: Bool
    var promptIntelligenceEnabled: Bool?
    var savedContext: String?
    var customInstructions: String
    var profession: String
    var answerLength: AnswerLength
    var answerFormat: AnswerFormat
    var totalCost: Double
    var dailyCosts: [String: Double]
    var monthlyCosts: [String: Double]
    var totalMessages: Int
    var costPerModel: [String: Double]
    var memories: [AppMemory]
    
    enum AppTheme: String, Codable {
        case system, light, dark
    }
    
    enum MapProvider: String, Codable {
        case apple, google
    }
    
    enum AnswerLength: String, Codable {
        case short, medium, long

        var promptLabel: String {
            switch self {
            case .short: return "kort och tät"
            case .medium: return "balanserad"
            case .long: return "utförlig när det behövs"
            }
        }
    }
    
    enum AnswerFormat: String, Codable {
        case concise, detailed, structured

        var promptLabel: String {
            switch self {
            case .concise: return "kortfattat"
            case .detailed: return "detaljerat"
            case .structured: return "strukturerat med tydlig markdown"
            }
        }
    }
    
    static var `default`: AppSettings {
        AppSettings(
            selectedModelId: "grok-4.1-fast",
            codeModelId: "qwen3.6-plus",
            discoveryModelId: "qwen1.7b",
            imageGenModelId: "black-forest-labs/flux.2-klein-4b",
            videoGenModelId: "google/veo-3.1-lite",
            thinkingEnabledByModel: [:],
            theme: .system,
            language: "sv",
            voiceId: "google-gemini-live",
            incognitoMode: false,
            pushNotifications: true,
            mapProvider: .apple,
            memoryEnabled: true,
            memorySearchEnabled: true,
            promptIntelligenceEnabled: true,
            savedContext: "",
            customInstructions: "",
            profession: "",
            answerLength: .medium,
            answerFormat: .detailed,
            totalCost: 0.0,
            dailyCosts: [:],
            monthlyCosts: [:],
            totalMessages: 0,
            costPerModel: [:],
            memories: []
        )
    }
}

extension AppSettings {
    func isThinkingEnabled(for model: AIModel) -> Bool {
        guard model.supportsThinking else { return false }
        return thinkingEnabledByModel?[model.id] ?? false
    }

    var usesPromptIntelligence: Bool {
        promptIntelligenceEnabled ?? true
    }

    var contextFile: String {
        savedContext ?? ""
    }
}
