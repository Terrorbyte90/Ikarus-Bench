import Foundation
import SwiftUI

@MainActor
class OpenRouterService: ObservableObject {
    static let shared = OpenRouterService()

    private nonisolated static let baseURL = "https://openrouter.ai/api/v1"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_OPENROUTER_KEY") ?? ""
    }
    
    private init() {}

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    nonisolated func chatCompletion(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double = 0.7,
        maxTokens: Int? = nil,
        thinking: Bool = false
    ) async throws -> OpenRouterResponse {
        var body = requestBody(
            messages: messages,
            model: model,
            temperature: temperature,
            maxTokens: maxTokens,
            thinking: thinking,
            stream: false
        )
        body["stream_options"] = nil
        let request = try await makeRequest(body: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)
        
        return try JSONDecoder().decode(OpenRouterResponse.self, from: data)
    }

    nonisolated func generateImage(
        prompt: String,
        model: AIModel,
        aspectRatio: String,
        imageSize: String
    ) async throws -> OpenRouterImageGeneration {
        var body = requestBody(
            messages: [OpenRouterMessage(role: "user", content: prompt)],
            model: model.openRouterSlug,
            temperature: 0.7,
            maxTokens: nil,
            thinking: false,
            stream: false
        )
        body["modalities"] = model.openRouterSlug.contains("flux") || model.openRouterSlug.contains("sourceful") ? ["image"] : ["image", "text"]
        var imageConfig: [String: Any] = [
            "aspect_ratio": aspectRatio
        ]
        if model.openRouterSlug.contains("gemini") {
            imageConfig["image_size"] = imageSize
        }
        body["image_config"] = imageConfig
        let request = try await makeRequest(body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)
        let decoded: OpenRouterResponse
        do {
            decoded = try JSONDecoder().decode(OpenRouterResponse.self, from: data)
        } catch {
            throw OpenRouterError.requestFailed(200, "Kunde inte tolka bildsvaret från OpenRouter: \(error.localizedDescription)")
        }
        let images = decoded.choices.flatMap { choice in
            choice.message.images?.compactMap { $0.imageURL.url } ?? []
        }
        return OpenRouterImageGeneration(
            images: images,
            content: decoded.choices.first?.message.content ?? "",
            usage: decoded.usage
        )
    }

    nonisolated func submitVideoGeneration(
        prompt: String,
        model: AIModel,
        duration: Int,
        resolution: String,
        aspectRatio: String,
        generateAudio: Bool
    ) async throws -> OpenRouterVideoJob {
        let body: [String: Any] = [
            "model": model.openRouterSlug,
            "prompt": prompt,
            "duration": duration,
            "resolution": resolution,
            "aspect_ratio": aspectRatio,
            "generate_audio": generateAudio
        ]
        let request = try await makeRequest(body: body, path: "/videos")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)
        return try JSONDecoder().decode(OpenRouterVideoJob.self, from: data)
    }

    nonisolated func pollVideoJob(_ pollingURL: String) async throws -> OpenRouterVideoJob {
        let key = await MainActor.run { apiKey }
        guard let url = Self.openRouterURL(from: pollingURL) else { throw OpenRouterError.invalidResponse }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)
        return try JSONDecoder().decode(OpenRouterVideoJob.self, from: data)
    }

    nonisolated func downloadVideoAsset(for job: OpenRouterVideoJob) async throws -> String {
        let key = await MainActor.run { apiKey }
        let preferredURL = job.unsignedURLs?.first ?? "/videos/\(job.id)/content?index=0"
        guard let url = Self.openRouterURL(from: preferredURL) else { throw OpenRouterError.invalidResponse }
        var request = URLRequest(url: url)
        if url.host == "openrouter.ai" {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        let (temporaryURL, response) = try await URLSession.shared.download(for: request)
        let data = try Data(contentsOf: temporaryURL)
        try validateResponse(response, data: data)

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let folder = documents.appendingPathComponent("IkarusMedia", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appendingPathComponent("\(job.id).mp4")
        if FileManager.default.fileExists(atPath: target.path) {
            try FileManager.default.removeItem(at: target)
        }
        try FileManager.default.moveItem(at: temporaryURL, to: target)
        return target.absoluteString
    }
    
    nonisolated func streamChatCompletion(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double = 0.7,
        maxTokens: Int? = nil,
        thinking: Bool = false,
        onChunk: @escaping @MainActor (String) -> Void,
        onThinkingChunk: (@MainActor (String) -> Void)? = nil,
        onComplete: @escaping @MainActor (OpenRouterUsage?) -> Void
    ) async throws {
        let body = requestBody(
            messages: messages,
            model: model,
            temperature: temperature,
            maxTokens: maxTokens,
            thinking: thinking,
            stream: true
        )
        let request = try await makeRequest(body: body, timeoutInterval: 30)

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        if let httpResponse = response as? HTTPURLResponse, !(200..<300).contains(httpResponse.statusCode) {
            throw OpenRouterError.requestFailed(httpResponse.statusCode, "OpenRouter kunde inte starta streamen.")
        }

        var latestUsage: OpenRouterUsage?
        var pendingContent = ""
        var pendingThinking = ""
        var lastContentFlush = ContinuousClock.now
        var lastThinkingFlush = ContinuousClock.now
        let contentFlushInterval: Duration = .milliseconds(85)
        let thinkingFlushInterval: Duration = .milliseconds(160)
        let decoder = JSONDecoder()

        func flushContent(force: Bool = false) async {
            guard !pendingContent.isEmpty else { return }
            let now = ContinuousClock.now
            guard force || lastContentFlush.duration(to: now) >= contentFlushInterval || pendingContent.contains("\n") else { return }
            let chunk = pendingContent
            pendingContent = ""
            lastContentFlush = now
            await onChunk(chunk)
        }

        func flushThinking(force: Bool = false) async {
            guard !pendingThinking.isEmpty else { return }
            let now = ContinuousClock.now
            guard force || lastThinkingFlush.duration(to: now) >= thinkingFlushInterval || pendingThinking.contains("\n") else { return }
            let chunk = pendingThinking
            pendingThinking = ""
            lastThinkingFlush = now
            await onThinkingChunk?(chunk)
        }

        for try await line in bytes.lines {
            if line.hasPrefix("data: ") {
                let jsonStr = String(line.dropFirst(6))
                if jsonStr == "[DONE]" {
                    await flushThinking(force: true)
                    await flushContent(force: true)
                    await onComplete(latestUsage)
                    return
                }
                if let data = jsonStr.data(using: .utf8),
                   let chunk = try? decoder.decode(OpenRouterStreamChunk.self, from: data) {
                    if let error = chunk.error {
                        throw OpenRouterError.requestFailed(error.code, error.message)
                    }
                    if let usage = chunk.usage {
                        latestUsage = usage
                    }
                    if let thinking = chunk.choices.first?.delta.thinkingText, !thinking.isEmpty {
                        // Use append(contentsOf:) instead of += for better memory efficiency
                        pendingThinking.append(contentsOf: thinking)
                        await flushThinking()
                    }
                    if let content = chunk.choices.first?.delta.content {
                        // Use append(contentsOf:) instead of += for better memory efficiency
                        pendingContent.append(contentsOf: content)
                        await flushContent()
                    }
                }
            }
        }
        await flushThinking(force: true)
        await flushContent(force: true)
        await onComplete(latestUsage)
    }

    nonisolated func calculateCost(usage: OpenRouterUsage, model: AIModel) -> Double {
        let inputCost = Double(usage.promptTokens) / 1_000_000.0 * model.inputPricePerMillion
        let outputCost = Double(usage.completionTokens) / 1_000_000.0 * model.outputPricePerMillion
        return inputCost + outputCost
    }

    private nonisolated func requestBody(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double,
        maxTokens: Int?,
        thinking: Bool,
        stream: Bool
    ) -> [String: Any] {
        var body: [String: Any] = [
            "model": model,
            "messages": messages.map { $0.toDict() },
            "temperature": temperature,
            "stream": stream
        ]
        if let maxTokens {
            body["max_tokens"] = maxTokens
        }
        if thinking {
            body["reasoning"] = ["enabled": true]
            body["include_reasoning"] = true
        }
        if stream {
            body["stream_options"] = ["include_usage": true]
        }
        return body
    }

    private nonisolated func makeRequest(body: [String: Any], path: String = "/chat/completions", timeoutInterval: TimeInterval = 90) async throws -> URLRequest {
        let key = await MainActor.run { apiKey }
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw OpenRouterError.missingAPIKey }
        let url = Self.openRouterURL(from: path)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("https://ikarus.app", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Ikarus", forHTTPHeaderField: "X-Title")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = timeoutInterval
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private nonisolated static func openRouterURL(from value: String) -> URL? {
        if let absolute = URL(string: value), absolute.scheme != nil {
            return absolute
        }
        let normalized = value.hasPrefix("/api/v1") ? String(value.dropFirst("/api/v1".count)) : value
        let path = normalized.hasPrefix("/") ? normalized : "/\(normalized)"
        return URL(string: "\(baseURL)\(path)")
    }

    private nonisolated func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenRouterError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let apiError = try? JSONDecoder().decode(OpenRouterErrorResponse.self, from: data)
            let fallback = String(data: data, encoding: .utf8) ?? "Okänt OpenRouter-fel."
            throw OpenRouterError.requestFailed(httpResponse.statusCode, apiError?.error.message ?? fallback)
        }
    }
}

struct OpenRouterMessage: Codable {
    let role: String
    let content: String
    let images: [OpenRouterImage]?

    init(role: String, content: String, images: [OpenRouterImage]? = nil) {
        self.role = role
        self.content = content
        self.images = images
    }
    
    func toDict() -> [String: Any] {
        guard let images, !images.isEmpty else {
            return ["role": role, "content": content]
        }
        // Multimodal: content is an array of parts
        var parts: [[String: Any]] = [["type": "text", "text": content]]
        for image in images {
            var imagePart: [String: Any] = ["type": image.type ?? "image_url"]
            imagePart["image_url"] = ["url": image.imageURL.url]
            parts.append(imagePart)
        }
        return ["role": role, "content": parts]
    }
}

struct OpenRouterImage: Codable {
    let type: String?
    let imageURL: OpenRouterImageURL

    enum CodingKeys: String, CodingKey {
        case type
        case imageURL = "image_url"
    }
}

struct OpenRouterImageURL: Codable {
    let url: String
}

struct OpenRouterImageGeneration {
    let images: [String]
    let content: String
    let usage: OpenRouterUsage?
}

struct OpenRouterResponse: Codable {
    let id: String
    let choices: [OpenRouterChoice]
    let usage: OpenRouterUsage?
}

struct OpenRouterChoice: Codable {
    let message: OpenRouterResponseMessage
    let finishReason: String?
    
    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
}

struct OpenRouterResponseMessage: Codable {
    let role: String?
    let content: String?
    let images: [OpenRouterImage]?
}

private struct OpenRouterStreamChunk: Codable {
    let choices: [OpenRouterStreamChoice]
    let usage: OpenRouterUsage?
    let error: OpenRouterAPIError?
}

private struct OpenRouterStreamChoice: Codable {
    let delta: OpenRouterStreamDelta
}

private struct OpenRouterStreamDelta: Codable {
    let content: String?
    let reasoning: String?
    let reasoningContent: String?

    var thinkingText: String? {
        reasoning ?? reasoningContent
    }

    enum CodingKeys: String, CodingKey {
        case content
        case reasoning
        case reasoningContent = "reasoning_content"
    }
}

struct OpenRouterUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        promptTokens = try container.decodeIfPresent(Int.self, forKey: .promptTokens) ?? 0
        completionTokens = try container.decodeIfPresent(Int.self, forKey: .completionTokens) ?? 0
        totalTokens = try container.decodeIfPresent(Int.self, forKey: .totalTokens) ?? promptTokens + completionTokens
    }
}

struct OpenRouterVideoJob: Codable {
    let id: String
    let pollingURL: String?
    let status: String
    let unsignedURLs: [String]?
    let usage: OpenRouterVideoUsage?
    let error: String?

    enum CodingKeys: String, CodingKey {
        case id
        case pollingURL = "polling_url"
        case status
        case unsignedURLs = "unsigned_urls"
        case usage
        case error
    }

    var isActive: Bool {
        status == "pending" || status == "queued" || status == "in_progress" || status == "processing"
    }
}

struct OpenRouterVideoUsage: Codable {
    let cost: Double?
    let isBYOK: Bool?

    enum CodingKeys: String, CodingKey {
        case cost
        case isBYOK = "is_byok"
    }
}

private struct OpenRouterErrorResponse: Codable {
    let error: OpenRouterAPIError
}

private struct OpenRouterAPIError: Codable {
    let code: Int
    let message: String
}

enum OpenRouterError: LocalizedError {
    case missingAPIKey
    case requestFailed(Int, String)
    case invalidResponse
    case decodingError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OpenRouter API-nyckel saknas. Lägg in den i Inställningar."
        case .requestFailed(let status, let message):
            return "OpenRouter svarade med \(status): \(message)"
        case .invalidResponse:
            return "OpenRouter skickade ett ogiltigt svar."
        case .decodingError:
            return "Kunde inte tolka svaret från OpenRouter."
        }
    }
}
