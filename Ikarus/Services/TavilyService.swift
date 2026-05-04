import Foundation

@MainActor
class TavilyService: ObservableObject {
    static let shared = TavilyService()
    
    private let baseURL = "https://api.tavily.com/search"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_TAVILY_KEY") ?? ""
    }
    
    private init() {}
    
    func search(query: String, maxResults: Int = 5) async throws -> [TavilyResult] {
        guard let url = URL(string: baseURL) else {
            throw TavilyError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "api_key": apiKey,
            "query": query,
            "max_results": maxResults,
            "include_answer": true,
            "include_domains": [],
            "exclude_domains": []
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw TavilyError.requestFailed
        }
        
        let decoded = try JSONDecoder().decode(TavilyResponse.self, from: data)
        return decoded.results
    }
    
    func searchForNews(query: String, category: String) async throws -> [TavilyResult] {
        let fullQuery = "\(category) \(query) senaste nyheterna"
        return try await search(query: fullQuery, maxResults: 8)
    }
}

struct TavilyResponse: Codable {
    let results: [TavilyResult]
    let answer: String?
}

struct TavilyResult: Codable {
    let title: String
    let url: String
    let content: String
    let score: Double?
    let publishedDate: String?
}

enum TavilyError: Error {
    case invalidURL
    case requestFailed
    case decodingError
}
