import Foundation

@MainActor
class TavilyService: ObservableObject {
    static let shared = TavilyService()
    
    private let baseURL = "https://api.tavily.com/search"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_TAVILY_KEY") ?? ""
    }
    
    private init() {}

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    func search(query: String, maxResults: Int = 5, topic: String = "general", days: Int? = nil) async throws -> TavilyResponse {
        guard isConfigured else { throw TavilyError.missingAPIKey }
        guard let url = URL(string: baseURL) else {
            throw TavilyError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var body: [String: Any] = [
            "query": query,
            "max_results": maxResults,
            "topic": topic,
            "search_depth": "basic",
            "include_answer": "basic",
            "include_raw_content": "markdown",
            "include_images": true,
            "include_image_descriptions": true,
            "include_favicon": true,
            "include_domains": [],
            "exclude_domains": []
        ]
        if let days {
            body["days"] = days
            body["time_range"] = days <= 1 ? "day" : "week"
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw TavilyError.requestFailed((response as? HTTPURLResponse)?.statusCode ?? -1, body)
        }

        return try JSONDecoder().decode(TavilyResponse.self, from: data)
    }

    func searchNewsResponse(query: String, category: String) async throws -> TavilyResponse {
        let fullQuery = newsQuery(query: query, category: category)
        return try await search(query: fullQuery, maxResults: 10, topic: "news", days: 7)
    }
    
    func searchForNews(query: String, category: String) async throws -> [TavilyResult] {
        try await searchNewsResponse(query: query, category: category).results
    }

    private func newsQuery(query: String, category: String) -> String {
        let base = categoryQuery(category)
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let extra = trimmedQuery.localizedCaseInsensitiveCompare(category) == .orderedSame ? "" : " \(trimmedQuery)"
        return "\(base)\(extra) senaste nyheterna idag Sverige internationellt trovärdiga källor"
    }

    private func categoryQuery(_ category: String) -> String {
        switch category.lowercased() {
        case "för dig", "toppnyheter":
            return "viktiga toppnyheter teknik ekonomi kultur sport vetenskap"
        case "tech & science":
            return "teknik AI vetenskap forskning startups Apple OpenAI"
        case "business":
            return "ekonomi börsen företag finans räntor marknad"
        case "lifestyle":
            return "livsstil hälsa resor mat design"
        case "entertainment":
            return "film musik tv spel underhållning"
        case "arts & culture":
            return "kultur konst litteratur museum scen"
        case "sports":
            return "sport fotboll hockey tennis resultat"
        default:
            return category
        }
    }
}

struct TavilyResponse: Codable {
    let results: [TavilyResult]
    let answer: String?
    let images: [TavilyImage]?
}

struct TavilyResult: Codable {
    let title: String
    let url: String
    let content: String
    let rawContent: String?
    let score: Double?
    let publishedDate: String?
    let images: [TavilyImage]?
    let favicon: String?

    enum CodingKeys: String, CodingKey {
        case title
        case url
        case content
        case rawContent = "raw_content"
        case score
        case publishedDate = "published_date"
        case images
        case favicon
    }

    var bestImageURL: String? {
        images?.first?.url
    }

    var bestContent: String {
        let raw = rawContent?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? content : raw
    }
}

struct TavilyImage: Codable {
    let url: String
    let description: String?

    init(url: String, description: String? = nil) {
        self.url = url
        self.description = description
    }

    init(from decoder: Decoder) throws {
        let container = try? decoder.singleValueContainer()
        if let stringURL = try? container?.decode(String.self) {
            url = stringURL
            description = nil
            return
        }

        let keyed = try decoder.container(keyedBy: CodingKeys.self)
        url = try keyed.decode(String.self, forKey: .url)
        description = try keyed.decodeIfPresent(String.self, forKey: .description)
    }
}

enum TavilyError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case requestFailed(Int, String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Tavily API-nyckel saknas. Lägg in den i Inställningar."
        case .invalidURL:
            return "Tavily URL är ogiltig."
        case .requestFailed(let status, let body):
            return "Tavily svarade med \(status): \(body)"
        case .decodingError:
            return "Kunde inte tolka Tavily-svaret."
        }
    }
}
