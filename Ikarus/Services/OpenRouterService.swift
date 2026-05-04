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
    
    func chatCompletion(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double = 0.7,
        maxTokens: Int? = nil,
        thinking: Bool = false
    ) async throws -> OpenRouterResponse {
        let url = URL(string: "\(baseURL)/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("https://ikarus.app", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Ikarus", forHTTPHeaderField: "X-Title")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var body: [String: Any] = [
            "model": model,
            "messages": messages.map { $0.toDict() }
        ]
        if let maxTokens = maxTokens {
            body["max_tokens"] = maxTokens
        }
        if thinking {
            body["include_reasoning"] = true
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw OpenRouterError.requestFailed
        }
        
        return try JSONDecoder().decode(OpenRouterResponse.self, from: data)
    }
    
    func streamChatCompletion(
        messages: [OpenRouterMessage],
        model: String,
        temperature: Double = 0.7,
        maxTokens: Int? = nil,
        thinking: Bool = false,
        onChunk: @escaping (String) -> Void,
        onComplete: @escaping (OpenRouterUsage?) -> Void
    ) async throws {
        let url = URL(string: "\(baseURL)/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("https://ikarus.app", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Ikarus", forHTTPHeaderField: "X-Title")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var body: [String: Any] = [
            "model": model,
            "messages": messages.map { $0.toDict() },
            "stream": true
        ]
        if let maxTokens = maxTokens {
            body["max_tokens"] = maxTokens
        }
        if thinking {
            body["include_reasoning"] = true
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw OpenRouterError.requestFailed
        }
        
        for try await line in bytes.lines {
            if line.hasPrefix("data: ") {
                let jsonStr = String(line.dropFirst(6))
                if jsonStr == "[DONE]" {
                    onComplete(nil)
                    return
                }
                if let data = jsonStr.data(using: .utf8),
                   let chunk = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = chunk["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let delta = firstChoice["delta"] as? [String: Any] {
                    if let content = delta["content"] as? String {
                        onChunk(content)
                    }
                    if let reasoning = delta["reasoning"] as? String {
                        onChunk(reasoning)
                    }
                }
            }
        }
        onComplete(nil)
    }
    
    func calculateCost(usage: OpenRouterUsage, model: AIModel) -> Double {
        let inputCost = Double(usage.promptTokens) / 1_000_000.0 * model.inputPricePerMillion
        let outputCost = Double(usage.completionTokens) / 1_000_000.0 * model.outputPricePerMillion
        return inputCost + outputCost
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

enum OpenRouterError: Error {
    case requestFailed
    case invalidResponse
    case decodingError
}
