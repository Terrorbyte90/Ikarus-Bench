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
    var mediaUnitPrice: Double? = nil
    var mediaUnitLabel: String? = nil
    var mediaKind: String? = nil
    
    var displayName: String {
        name
    }
    
    var priceDisplay: String {
        if let mediaUnitPrice, let mediaUnitLabel {
            return "från $\(String(format: "%.4f", mediaUnitPrice)) \(mediaUnitLabel)"
        }
        if isLocal {
            return "Gratis"
        }
        return "$\(String(format: "%.2f", inputPricePerMillion))/in · $\(String(format: "%.2f", outputPricePerMillion))/out"
    }
    
    var isPremium: Bool {
        isPro || isMax
    }

    var supportedVideoDurations: [Int] {
        switch openRouterSlug {
        case "google/veo-3.1-lite", "google/veo-3.1-fast", "google/veo-3.1":
            return [4, 6, 8]
        case "kwaivgi/kling-v3.0-pro", "kwaivgi/kling-v3.0-std":
            return Array(3...15)
        case "bytedance/seedance-2.0-fast", "bytedance/seedance-2.0":
            return Array(4...15)
        case "alibaba/wan-2.7":
            return [2, 3, 4, 5, 6, 7, 8, 9, 10]
        case "openai/sora-2-pro":
            return [4, 8, 12, 16, 20]
        default:
            return [4, 5, 6, 8, 10]
        }
    }

    var supportedVideoResolutions: [String] {
        switch openRouterSlug {
        case "google/veo-3.1-lite":
            return ["720p", "1080p"]
        case "google/veo-3.1-fast", "google/veo-3.1":
            return ["720p", "1080p", "4K"]
        case "kwaivgi/kling-v3.0-pro", "kwaivgi/kling-v3.0-std":
            return ["720p"]
        case "bytedance/seedance-2.0-fast":
            return ["480p", "720p"]
        case "bytedance/seedance-2.0":
            return ["480p", "720p", "1080p"]
        case "alibaba/wan-2.7", "openai/sora-2-pro":
            return ["720p", "1080p"]
        default:
            return ["720p"]
        }
    }

    var supportedVideoAspectRatios: [String] {
        switch openRouterSlug {
        case "alibaba/wan-2.7":
            return ["16:9", "9:16", "1:1", "4:3", "3:4"]
        case "kwaivgi/kling-v3.0-pro", "kwaivgi/kling-v3.0-std":
            return ["16:9", "9:16", "1:1"]
        case "bytedance/seedance-2.0-fast", "bytedance/seedance-2.0":
            return ["16:9", "9:16", "1:1", "4:3", "3:4", "21:9", "9:21"]
        default:
            return ["16:9", "9:16"]
        }
    }

    func estimatedVideoCost(duration: Int, resolution: String, generateAudio: Bool = true) -> Double {
        switch openRouterSlug {
        case "google/veo-3.1-lite":
            if resolution == "720p" { return Double(duration) * (generateAudio ? 0.05 : 0.03) }
            return Double(duration) * (generateAudio ? 0.08 : 0.05)
        case "google/veo-3.1-fast":
            if resolution == "4K" { return Double(duration) * (generateAudio ? 0.30 : 0.25) }
            if resolution == "720p" { return Double(duration) * (generateAudio ? 0.10 : 0.08) }
            return Double(duration) * (generateAudio ? 0.12 : 0.10)
        case "google/veo-3.1":
            if resolution == "4K" { return Double(duration) * (generateAudio ? 0.60 : 0.40) }
            return Double(duration) * (generateAudio ? 0.40 : 0.20)
        case "openai/sora-2-pro":
            return Double(duration) * (resolution == "720p" ? 0.30 : 0.50)
        case "kwaivgi/kling-v3.0-pro":
            return Double(duration) * (generateAudio ? 0.168 : 0.112)
        case "kwaivgi/kling-v3.0-std":
            return Double(duration) * (generateAudio ? 0.126 : 0.084)
        case "alibaba/wan-2.7":
            return Double(duration) * 0.10
        case "bytedance/seedance-2.0-fast":
            return Double(duration) * (resolution == "480p" ? 0.03 : 0.045)
        case "bytedance/seedance-2.0":
            let rate = resolution == "1080p" ? 0.08 : (resolution == "720p" ? 0.06 : 0.04)
            return Double(duration) * rate
        default:
            return (mediaUnitPrice ?? 0) * Double(duration)
        }
    }

    func validVideoRequest(duration: Int, resolution: String, aspectRatio: String) -> (duration: Int, resolution: String, aspectRatio: String) {
        let durations = supportedVideoDurations
        let validDuration = durations.min { abs($0 - duration) < abs($1 - duration) } ?? durations[0]
        let validResolution = supportedVideoResolutions.contains(resolution) ? resolution : supportedVideoResolutions[0]
        let validAspectRatio = supportedVideoAspectRatios.contains(aspectRatio) ? aspectRatio : supportedVideoAspectRatios[0]
        return (validDuration, validResolution, validAspectRatio)
    }
    
    static let allModels: [AIModel] = [
        AIModel(
            id: "qwen3.6-plus",
            name: "Qwen3.6 Plus",
            openRouterSlug: "qwen/qwen3.6-plus",
            subtitle: "Alibaba · Senaste flaggskeppet",
            inputPricePerMillion: 0.325,
            outputPricePerMillion: 1.95,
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
            inputPricePerMillion: 5.00,
            outputPricePerMillion: 25.00,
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
            inputPricePerMillion: 2.00,
            outputPricePerMillion: 12.00,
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
            inputPricePerMillion: 0.25,
            outputPricePerMillion: 1.50,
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
            inputPricePerMillion: 5.00,
            outputPricePerMillion: 30.00,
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
            inputPricePerMillion: 2.50,
            outputPricePerMillion: 15.00,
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
            inputPricePerMillion: 0.03,
            outputPricePerMillion: 0.14,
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
            inputPricePerMillion: 0.14,
            outputPricePerMillion: 0.28,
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
            inputPricePerMillion: 0.435,
            outputPricePerMillion: 0.87,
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
            inputPricePerMillion: 0.039,
            outputPricePerMillion: 0.18,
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
            outputPricePerMillion: 1.20,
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
            inputPricePerMillion: 0.08,
            outputPricePerMillion: 0.30,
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
            inputPricePerMillion: 0.06,
            outputPricePerMillion: 0.24,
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
            inputPricePerMillion: 0.75,
            outputPricePerMillion: 3.50,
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
            inputPricePerMillion: 0.20,
            outputPricePerMillion: 0.50,
            iconName: "grok",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false
        )
    ]

    // MARK: - Lokala modeller (Lazy-loaded endast när användarens väljer dem)
    static let localModels: [AIModel] = [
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
            name: "Qwen1.7B (Betaversion)",
            openRouterSlug: "local/qwen1.7b",
            subtitle: "Lokal modell · Ingen API-kostnad · Beta",
            inputPricePerMillion: 0.00,
            outputPricePerMillion: 0.00,
            iconName: "qwen",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: true
        )
    ]
    
    static let defaultModel = AIModel.allModels.first { $0.id == "grok-4.1-fast" }!

    static let imageGenerationModels: [AIModel] = [
        AIModel(
            id: "black-forest-labs/flux.2-klein-4b",
            name: "FLUX.2 Klein",
            openRouterSlug: "black-forest-labs/flux.2-klein-4b",
            subtitle: "Black Forest Labs · Billig bildmodell",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "sparkles",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.0034,
            mediaUnitLabel: "/bild",
            mediaKind: "image"
        ),
        AIModel(
            id: "openai/gpt-5-image-mini",
            name: "GPT-5 Image Mini",
            openRouterSlug: "openai/gpt-5-image-mini",
            subtitle: "OpenAI · Billig multimodal bild",
            inputPricePerMillion: 2.50,
            outputPricePerMillion: 2.00,
            iconName: "chatgpt",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.0080,
            mediaUnitLabel: "/bild",
            mediaKind: "image"
        ),
        AIModel(
            id: "google/gemini-3-pro-image-preview",
            name: "Nano Banana Pro",
            openRouterSlug: "google/gemini-3-pro-image-preview",
            subtitle: "Google · Premium bildkvalitet",
            inputPricePerMillion: 2.00,
            outputPricePerMillion: 12.00,
            iconName: "gemini",
            supportsThinking: false,
            isPro: true,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.1200,
            mediaUnitLabel: "/bild",
            mediaKind: "image"
        ),
        AIModel(
            id: "openai/gpt-5.4-image-2",
            name: "GPT-5.4 Image 2",
            openRouterSlug: "openai/gpt-5.4-image-2",
            subtitle: "OpenAI · Bästa text- och bildförståelse",
            inputPricePerMillion: 8.00,
            outputPricePerMillion: 15.00,
            iconName: "chatgpt",
            supportsThinking: false,
            isPro: true,
            isMax: true,
            isLocal: false,
            mediaUnitPrice: 0.0300,
            mediaUnitLabel: "/bild",
            mediaKind: "image"
        )
    ]

    static let videoGenerationModels: [AIModel] = [
        AIModel(
            id: "google/veo-3.1-lite",
            name: "Veo 3.1 Lite",
            openRouterSlug: "google/veo-3.1-lite",
            subtitle: "Google · Billig Veo",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "gemini",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.03,
            mediaUnitLabel: "/sek",
            mediaKind: "video"
        ),
        AIModel(
            id: "kwaivgi/kling-v3.0-std",
            name: "Kling 3.0 Standard",
            openRouterSlug: "kwaivgi/kling-v3.0-std",
            subtitle: "Kuaishou · Prisvärd snabb video",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "sparkles",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.126,
            mediaUnitLabel: "/sek med ljud",
            mediaKind: "video"
        ),
        AIModel(
            id: "bytedance/seedance-2.0-fast",
            name: "Seedance 2.0 Fast",
            openRouterSlug: "bytedance/seedance-2.0-fast",
            subtitle: "ByteDance · Snabb och flexibel",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "sparkles",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.045,
            mediaUnitLabel: "/sek est.",
            mediaKind: "video"
        ),
        AIModel(
            id: "google/veo-3.1-fast",
            name: "Veo 3.1 Fast",
            openRouterSlug: "google/veo-3.1-fast",
            subtitle: "Google · Snabb premiumvideo",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "gemini",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.08,
            mediaUnitLabel: "/sek",
            mediaKind: "video"
        ),
        AIModel(
            id: "kwaivgi/kling-v3.0-pro",
            name: "Kling 3.0 Pro",
            openRouterSlug: "kwaivgi/kling-v3.0-pro",
            subtitle: "Kuaishou · Premium video",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "sparkles",
            supportsThinking: false,
            isPro: true,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.168,
            mediaUnitLabel: "/sek med ljud",
            mediaKind: "video"
        ),
        AIModel(
            id: "alibaba/wan-2.7",
            name: "Wan 2.7",
            openRouterSlug: "alibaba/wan-2.7",
            subtitle: "Alibaba · Senaste Wan",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "qwen",
            supportsThinking: false,
            isPro: false,
            isMax: false,
            isLocal: false,
            mediaUnitPrice: 0.10,
            mediaUnitLabel: "/sek",
            mediaKind: "video"
        ),
        AIModel(
            id: "openai/sora-2-pro",
            name: "Sora 2 Pro",
            openRouterSlug: "openai/sora-2-pro",
            subtitle: "OpenAI · Flaggskeppsvideo",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "chatgpt",
            supportsThinking: false,
            isPro: true,
            isMax: true,
            isLocal: false,
            mediaUnitPrice: 0.30,
            mediaUnitLabel: "/sek",
            mediaKind: "video"
        ),
        AIModel(
            id: "google/veo-3.1",
            name: "Veo 3.1",
            openRouterSlug: "google/veo-3.1",
            subtitle: "Google · Högsta videokvalitet",
            inputPricePerMillion: 0,
            outputPricePerMillion: 0,
            iconName: "gemini",
            supportsThinking: false,
            isPro: true,
            isMax: true,
            isLocal: false,
            mediaUnitPrice: 0.20,
            mediaUnitLabel: "/sek",
            mediaKind: "video"
        )
    ]
    
    static func model(by id: String) -> AIModel? {
        (allModels + imageGenerationModels + videoGenerationModels).first { $0.id == id }
    }
    
    // MARK: - Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: AIModel, rhs: AIModel) -> Bool {
        lhs.id == rhs.id
    }
}
