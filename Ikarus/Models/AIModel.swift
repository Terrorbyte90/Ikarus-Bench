import SwiftUI

struct AIModel: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let openRouterSlug: String
    let subtitle: String
    let inputPricePerMillion: Double  // USD
    let outputPricePerMillion: Double // USD
    let iconName: String              // SF Symbol or asset name
    let supportsThinking: Bool
    let isPro: Bool
    let isMax: Bool
    let isLocal: Bool
    
    var displayName: String {
        name
    }
    
    var priceDisplay: String {
        if isLocal {
            return "Gratis"
        }
        return "$\(String(format: "%.2f", inputPricePerMillion))/in · $\(String(format: "%.2f", outputPricePerMillion))/out"
    }
    
    var isPremium: Bool {
        isPro || isMax
    }
    
    static let allModels: [AIModel] = [
        AIModel(
            id: "qwen3.6-plus",
            name: "Qwen3.6 Plus",
            openRouterSlug: "qwen/qwen3.6-plus",
            subtitle: "Alibaba · Senaste flaggskeppet",
            inputPricePerMillion: 0.40,
            outputPricePerMillion: 1.20,
            iconName: "qwen",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "claude-sonnet-4.6",
            name: "Claude Sonnet 4.6",
            openRouterSlug: "anthropic/claude-sonnet-4.6",
            subtitle: "Anthropic · Balanserad prestanda",
            inputPricePerMillion: 3.00,
            outputPricePerMillion: 15.00,
            iconName: "claude",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "claude-opus-4.7",
            name: "Claude Opus 4.7",
            openRouterSlug: "anthropic/claude-opus-4.7",
            subtitle: "Anthropic · Kraftfullaste modellen",
            inputPricePerMillion: 15.00,
            outputPricePerMillion: 75.00,
            iconName: "claude",
            supportsThinking: true,
            isPro: true,
            isMax: true,
            isLocal: false
        ),
        AIModel(
            id: "gemini-3.1-pro",
            name: "Gemini 3.1 Pro",
            openRouterSlug: "google/gemini-3.1-pro-preview",
            subtitle: "Google · Avancerad resonemang",
            inputPricePerMillion: 1.25,
            outputPricePerMillion: 5.00,
            iconName: "gemini",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "gemini-3.1-flash",
            name: "Gemini 3.1 Flash",
            openRouterSlug: "google/gemini-3.1-flash-lite-preview",
            subtitle: "Google · Snabb och effektiv",
            inputPricePerMillion: 0.30,
            outputPricePerMillion: 1.20,
            iconName: "gemini",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "gpt-5.5",
            name: "ChatGPT 5.5",
            openRouterSlug: "openai/gpt-5.5",
            subtitle: "OpenAI · Senaste flaggskeppet",
            inputPricePerMillion: 2.50,
            outputPricePerMillion: 10.00,
            iconName: "chatgpt",
            supportsThinking: true,
            isPro: true,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "gpt-5.4",
            name: "ChatGPT 5.4",
            openRouterSlug: "openai/gpt-5.4",
            subtitle: "OpenAI · Föregående flaggskepp",
            inputPricePerMillion: 2.00,
            outputPricePerMillion: 8.00,
            iconName: "chatgpt",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "gpt-oss-20b",
            name: "ChatGPT Nano",
            openRouterSlug: "openai/gpt-oss-20b",
            subtitle: "OpenAI · Lättviktig modell",
            inputPricePerMillion: 0.10,
            outputPricePerMillion: 0.40,
            iconName: "chatgpt",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "deepseek-v4-flash",
            name: "Deepseek V4 Flash",
            openRouterSlug: "deepseek/deepseek-v4-flash",
            subtitle: "Deepseek · Snabb och prisvärd",
            inputPricePerMillion: 0.15,
            outputPricePerMillion: 0.60,
            iconName: "deepseek",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "deepseek-v4-pro",
            name: "Deepseek V4 Pro",
            openRouterSlug: "deepseek/deepseek-v4-pro",
            subtitle: "Deepseek · Avancerad kodning",
            inputPricePerMillion: 0.50,
            outputPricePerMillion: 2.00,
            iconName: "deepseek",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "gpt-oss-120b",
            name: "GPT-OSS-120B",
            openRouterSlug: "openai/gpt-oss-120b",
            subtitle: "OpenAI · Open source 120B",
            inputPricePerMillion: 0.20,
            outputPricePerMillion: 0.80,
            iconName: "chatgpt",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "minimax-2.7",
            name: "MiniMax 2.7",
            openRouterSlug: "minimax/minimax-m2.7",
            subtitle: "MiniMax · Hög prestanda",
            inputPricePerMillion: 0.30,
            outputPricePerMillion: 1.00,
            iconName: "minimax",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "llama-4-scout",
            name: "Llama 4 Scout",
            openRouterSlug: "meta-llama/llama-4-scout",
            subtitle: "Meta · Open source",
            inputPricePerMillion: 0.25,
            outputPricePerMillion: 0.80,
            iconName: "llama",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "qwen3-14b",
            name: "Qwen3-14B",
            openRouterSlug: "qwen/qwen3-14b",
            subtitle: "Alibaba · Mellanstor modell",
            inputPricePerMillion: 0.15,
            outputPricePerMillion: 0.50,
            iconName: "qwen",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "kimi-k2.6",
            name: "Kimi K2.6",
            openRouterSlug: "moonshotai/kimi-k2.6",
            subtitle: "Moonshot · Lång kontext",
            inputPricePerMillion: 0.50,
            outputPricePerMillion: 2.00,
            iconName: "kimi",
            supportsThinking: true,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "grok-4.1-fast",
            name: "Grok 4.1 Fast",
            openRouterSlug: "x-ai/grok-4.1-fast",
            subtitle: "xAI · Snabb och direkt",
            inputPricePerMillion: 0.50,
            outputPricePerMillion: 2.00,
            iconName: "grok",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        ),
        AIModel(
            id: "apple-on-device",
            name: "Apple On-Device",
            openRouterSlug: "apple/on-device",
            subtitle: "Apple · Foundation Models",
            inputPricePerMillion: 0.00,
            outputPricePerMillion: 0.00,
            iconName: "applelogo",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: true
        ),
        AIModel(
            id: "qwen1.7b",
            name: "Qwen1.7B",
            openRouterSlug: "local/qwen1.7b",
            subtitle: "Lokal modell · Ingen API-kostnad",
            inputPricePerMillion: 0.00,
            outputPricePerMillion: 0.00,
            iconName: "qwen",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: true
        )
    ]
    
    static let defaultModel = AIModel.allModels.first { $0.id == "qwen1.7b" }!
    
    static func model(by id: String) -> AIModel? {
        allModels.first { $0.id == id }
    }
    
    // MARK: - Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: AIModel, rhs: AIModel) -> Bool {
        lhs.id == rhs.id
    }
}
