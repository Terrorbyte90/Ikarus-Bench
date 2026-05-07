import Foundation

@MainActor
class NewsGenerationService: ObservableObject {
    static let shared = NewsGenerationService()
    
    @Published var isGenerating: Bool = false
    @Published var articles: [NewsArticle] = []
    @Published var lastError: String?

    private var categoryCache: [String: (date: Date, articles: [NewsArticle])] = [:]
    private let cacheLifetime: TimeInterval = 10 * 60
    private var discoveryModelId: String {
        StorageService.shared.settings.discoveryModelId ?? "qwen1.7b"
    }
    
    private init() {}
    
    func generateNews(category: String, forceRefresh: Bool = false) async {
        let cacheKey = "\(category.lowercased())::\(discoveryModelId)"
        if !forceRefresh,
           let cached = categoryCache[cacheKey],
           Date().timeIntervalSince(cached.date) < cacheLifetime {
            articles = mergeArticles(cached.articles)
            return
        }

        isGenerating = true
        lastError = nil
        
        do {
            let tavilyResults = try await TavilyService.shared.searchForNews(
                query: category,
                category: category
            )
            
            var newArticles: [NewsArticle] = []
            
            for result in tavilyResults.prefix(4) {
                let prompt = """
                Du är Ikarus nyhetsredaktör. Skriv en egen svensk artikel baserad på källmaterialet nedan.
                Kopiera inte källtexten. Sammanfatta, förklara och formulera själv.

                Outputformat, exakt:
                TITEL: <kort svensk rubrik>
                INGRESS: <2-3 korta meningar>
                ARTIKEL:
                What: <vad har hänt>
                Context: <bakgrund och sammanhang>
                Why: <varför det spelar roll>
                Impact: <konsekvenser för läsaren/marknaden/samhället>
                Next: <vad som händer härnäst>
                
                Kategori: \(category)
                Källtitel: \(result.title)
                Publicerad: \(result.publishedDate ?? "okänt")
                Källa: \(result.url)
                Källmaterial:
                \(String(result.bestContent.prefix(4_000)))
                
                Svara bara med formatet ovan.
                """
                
                let generated = await generateArticleText(prompt: prompt, modelId: discoveryModelId)
                let parsed = parseGeneratedArticle(generated, fallbackTitle: result.title, fallbackIngress: result.content)
                
                let article = NewsArticle(
                    title: parsed.title,
                    ingress: parsed.ingress,
                    content: parsed.content,
                    imageUrl: result.bestImageURL ?? "",
                    timestamp: date(from: result.publishedDate) ?? Date(),
                    category: category,
                    sources: [NewsArticle.NewsSource(name: result.title, url: result.url)]
                )
                newArticles.append(article)
            }
            
            categoryCache[cacheKey] = (Date(), newArticles)
            articles = mergeArticles(newArticles)
        } catch {
            lastError = error.localizedDescription
            print("News generation error: \(error)")
        }
        
        isGenerating = false
    }

    private func generateArticleText(prompt: String, modelId: String) async -> String {
        let model = AIModel.model(by: modelId) ?? AIModel.model(by: "qwen1.7b") ?? .defaultModel
        if model.isLocal {
            return await LocalModelService.shared.generateResponse(
                prompt: prompt,
                modelId: model.id,
                maxTokens: 760
            )
        }

        do {
            let response = try await OpenRouterService.shared.chatCompletion(
                messages: [
                    OpenRouterMessage(role: "system", content: "Du är Ikarus nyhetsredaktör. Skriv egna, källbaserade artiklar på svenska. Kopiera inte källtext."),
                    OpenRouterMessage(role: "user", content: prompt)
                ],
                model: model.openRouterSlug,
                temperature: 0.35,
                maxTokens: 760,
                thinking: model.supportsThinking
            )
            return LocalResponseSanitizer.clean(response.choices.first?.message.content ?? "")
        } catch {
            lastError = error.localizedDescription
            return await LocalModelService.shared.generateResponse(
                prompt: prompt,
                modelId: "qwen1.7b",
                maxTokens: 760
            )
        }
    }

    private func mergeArticles(_ newArticles: [NewsArticle]) -> [NewsArticle] {
        let existingOtherCategories = articles.filter { existing in
            !newArticles.contains { $0.category == existing.category }
        }
        return (newArticles + existingOtherCategories)
            .uniquedBySourceURL()
            .sorted { $0.timestamp > $1.timestamp }
    }

    private func parseGeneratedArticle(_ text: String, fallbackTitle: String, fallbackIngress: String) -> (title: String, ingress: String, content: String) {
        let cleaned = LocalResponseSanitizer.clean(text)
        let title = value(after: "TITEL:", in: cleaned) ?? fallbackTitle
        let ingress = value(after: "INGRESS:", in: cleaned) ?? String(fallbackIngress.prefix(220))

        let content: String
        if let range = cleaned.range(of: "ARTIKEL:", options: .caseInsensitive) {
            content = String(cleaned[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            content = cleaned
        }

        return (title, ingress, content.isEmpty ? fallbackIngress : content)
    }

    private func value(after marker: String, in text: String) -> String? {
        guard let range = text.range(of: marker, options: .caseInsensitive) else { return nil }
        let rest = text[range.upperBound...]
        let line = rest.split(separator: "\n", maxSplits: 1).first.map(String.init) ?? ""
        let value = line.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func date(from value: String?) -> Date? {
        guard let value else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: value) { return date }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sv_SE")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: value)
    }
}

private extension Array where Element == NewsArticle {
    func uniquedBySourceURL() -> [NewsArticle] {
        var seen = Set<String>()
        var output: [NewsArticle] = []
        for article in self {
            let key = article.sources.first?.url ?? article.title
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            output.append(article)
        }
        return output
    }
}
