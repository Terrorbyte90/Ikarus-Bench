import Foundation
import SwiftUI

@MainActor
class OpenRouterService: ObservableObject {
    static let shared = OpenRouterService()
    
    private let baseURL = "https://openrouter.ai/api/v1"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_OPENROUTER_KEY") ?? ""
    }
    
    private init() {}

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    func chatCompletion(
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
        let request = try makeRequest(body: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)
        
        return try JSONDecoder().decode(OpenRouterResponse.self, from: data)
    }
    
    func streamChatCompletion(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double = 0.7,
        maxTokens: Int? = nil,
        thinking: Bool = false,
        onChunk: @escaping (String) -> Void,
        onThinkingChunk: ((String) -> Void)? = nil,
        onComplete: @escaping (OpenRouterUsage?) -> Void
    ) async throws {
        let body = requestBody(
            messages: messages,
            model: model,
            temperature: temperature,
            maxTokens: maxTokens,
            thinking: thinking,
            stream: true
        )
        let request = try makeRequest(body: body)
        
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        if let httpResponse = response as? HTTPURLResponse, !(200..<300).contains(httpResponse.statusCode) {
            throw OpenRouterError.requestFailed(httpResponse.statusCode, "OpenRouter kunde inte starta streamen.")
        }
        
        var latestUsage: OpenRouterUsage?
        for try await line in bytes.lines {
            if line.hasPrefix("data: ") {
                let jsonStr = String(line.dropFirst(6))
                if jsonStr == "[DONE]" {
                    onComplete(latestUsage)
                    return
                }
                if let data = jsonStr.data(using: .utf8),
                   let chunk = try? JSONDecoder().decode(OpenRouterStreamChunk.self, from: data) {
                    if let error = chunk.error {
                        throw OpenRouterError.requestFailed(error.code, error.message)
                    }
                    if let usage = chunk.usage {
                        latestUsage = usage
                    }
                    if let thinking = chunk.choices.first?.delta.thinkingText, !thinking.isEmpty {
                        onThinkingChunk?(thinking)
                    }
                    if let content = chunk.choices.first?.delta.content {
                        onChunk(content)
                    }
                }
            }
        }
        onComplete(latestUsage)
    }
    
    func calculateCost(usage: OpenRouterUsage, model: AIModel) -> Double {
        let inputCost = Double(usage.promptTokens) / 1_000_000.0 * model.inputPricePerMillion
        let outputCost = Double(usage.completionTokens) / 1_000_000.0 * model.outputPricePerMillion
        return inputCost + outputCost
    }

    private func requestBody(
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
            body["max_completion_tokens"] = maxTokens
        }
        if thinking {
            body["reasoning"] = ["enabled": true]
        }
        if stream {
            body["stream_options"] = ["include_usage": true]
        }
        return body
    }

    private func makeRequest(body: [String: Any]) throws -> URLRequest {
        guard isConfigured else { throw OpenRouterError.missingAPIKey }
        let url = URL(string: "\(baseURL)/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("https://ikarus.app", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Ikarus", forHTTPHeaderField: "X-Title")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func validateResponse(_ response: URLResponse, data: Data) throws {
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
    
    func toDict() -> [String: String] {
        ["role": role, "content": content]
    }
}

struct OpenRouterResponse: Codable {
    let id: String
    let choices: [OpenRouterChoice]
    let usage: OpenRouterUsage?
}

struct OpenRouterChoice: Codable {
    let message: OpenRouterMessage
    let finishReason: String?
    
    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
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
