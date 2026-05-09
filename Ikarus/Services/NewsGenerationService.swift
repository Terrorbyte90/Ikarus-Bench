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
    
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sv_SE")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    // MARK: - Persistence
    private static let persistKey = "ikarus.cachedDiscoveryArticles"
    private static let persistDateKey = "ikarus.cachedDiscoveryDate"
    private static let persistMaxAge: TimeInterval = 3 * 3600 // 3 hours on-disk

    private init() {
        loadPersistedArticles()
    }

    private func loadPersistedArticles() {
        guard
            let data = UserDefaults.standard.data(forKey: Self.persistKey),
            let savedDate = UserDefaults.standard.object(forKey: Self.persistDateKey) as? Date,
            Date().timeIntervalSince(savedDate) < Self.persistMaxAge,
            let saved = try? JSONDecoder().decode([NewsArticle].self, from: data),
            !saved.isEmpty
        else { return }
        articles = saved
    }

    private func persistArticles(_ list: [NewsArticle]) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        UserDefaults.standard.set(data, forKey: Self.persistKey)
        UserDefaults.standard.set(Date(), forKey: Self.persistDateKey)
    }

    /// Pre-generates news for all categories in parallel on app launch.
    func preGenerateAllCategories() {
        Task(priority: .background) {
            let categories = NewsCategory.allCategories.map { $0.name }
            await withTaskGroup(of: Void.self) { group in
                for category in categories {
                    group.addTask {
                        await self.generateNews(category: category, forceRefresh: true)
                    }
                }
            }
        }
    }
    
    /// Builds a Tavily search query string for the given news category.
    private static func tavilyQuery(category: String) -> String {
        switch category.lowercased() {
        case "tech & science":  return "latest technology science news"
        case "business":        return "latest business finance economy news"
        case "sports":          return "latest sports news results"
        case "entertainment":   return "latest entertainment celebrity news"
        case "arts & culture":  return "latest arts culture news"
        case "lifestyle":       return "latest lifestyle health wellness news"
        case "toppnyheter":     return "top breaking news today"
        default:                return "latest news \(category)"
        }
    }

    /// Returns the appropriate `days` window for a given news category.
    private static func tavilyDays(for category: String) -> Int {
        switch category.lowercased() {
        case "tech & science":
            return 3
        case "business":
            return 3
        case "sports":
            return 2
        case "entertainment", "arts & culture":
            return 5
        case "lifestyle":
            return 7
        default:
            return 7
        }
    }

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
            let days = NewsGenerationService.tavilyDays(for: category)
            let fullQuery = NewsGenerationService.tavilyQuery(category: category)
            let tavilyResponse = try await TavilyService.shared.search(
                query: fullQuery,
                maxResults: 10,
                topic: "news",
                days: days
            )
            let tavilyResults = tavilyResponse.results
                .filter { !$0.bestContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .uniquedByURL()

            let topResults = Array(tavilyResults.prefix(5))
            let modelId = discoveryModelId

            // Generate all articles in parallel
            let generatedArticles: [NewsArticle?] = await withTaskGroup(of: (Int, NewsArticle?).self) { group in
                for (index, result) in topResults.enumerated() {
                    group.addTask {
                        let prompt = await self.articlePrompt(for: result, category: category)
                        let generated = await self.generateArticleText(prompt: prompt, modelId: modelId)
                        let parsed = await self.parseGeneratedArticle(generated, fallbackTitle: result.title, fallbackIngress: result.content)
                        let fallback = await self.fallbackArticle(for: result, category: category)
                        let finalTitle = await self.cleanedTitle(parsed.title.isEmpty ? fallback.title : parsed.title)
                        let finalIngress = await self.compactIngress(parsed.ingress.isEmpty ? fallback.ingress : parsed.ingress)
                        let finalContent = await self.normalizedArticleContent(parsed.content.isEmpty ? fallback.content : parsed.content, fallback: fallback.content)
                        let article = NewsArticle(
                            title: finalTitle,
                            ingress: finalIngress,
                            content: finalContent,
                            imageUrl: await self.bestImageURL(for: result, responseImages: tavilyResponse.images, index: index),
                            timestamp: await self.date(from: result.publishedDate) ?? Date(),
                            category: category,
                            sources: [NewsArticle.NewsSource(name: result.title, url: result.url)]
                        )
                        return (index, article)
                    }
                }
                // Collect results preserving original order
                var indexed: [(Int, NewsArticle?)] = []
                for await item in group { indexed.append(item) }
                indexed.sort { $0.0 < $1.0 }
                return indexed.map(\.1)
            }

            let newArticles = generatedArticles.compactMap { $0 }

            if newArticles.isEmpty {
                lastError = "Tavily hittade inga användbara nyheter för \(category)."
            }

            categoryCache[cacheKey] = (Date(), newArticles)
            let merged = mergeArticles(newArticles)
            articles = merged
            persistArticles(merged)
        } catch {
            lastError = error.localizedDescription
            print("News generation error: \(error)")
        }

        isGenerating = false
    }

    private func articlePrompt(for result: TavilyResult, category: String) -> String {
        """
        Du är Ikarus nyhetsredaktör — en premium nyhetstjänst för teknik- och affärsintresserade.

        UPPGIFT: Skriv en välformulerad svensk nyhetsartikel från källmaterialet nedan.

        STIL & TON:
        - Aktiv röst, konkret språk. Inga passivkonstruktioner om möjligt.
        - Inled med det viktigaste — vad hände, inte varför du skriver.
        - Rubriken ska vara nyhetsmässig: 6–10 ord, konkret och informativ.
        - Ingressen fångar kärnan på max 2 meningar. Inga "nu har..."-inledningar.
        - Inga emojis, inga upprepningar, ingen fluff.

        KVALITETSKRAV:
        - Sätt nyheten i sammanhang: vad betyder det för läsaren?
        - Om det finns siffror, citat eller specifika fakta — använd dem.
        - Välj bort oviktig bakgrundsinformation om utrymmet är begränsat.

        OUTPUTFORMAT (exakt dessa etiketter):
        RUBRIK: <6–10 ords rubrik>
        INGRESS: <2 meningar max>
        ARTIKEL:
        Vad hände: <konkret händelse, 1–2 meningar>
        Kontext: <nödvändig bakgrund>
        Varför viktigt: <relevans för läsaren>
        Konsekvens: <troliga följder>
        Nästa steg: <vad som kan hända härnäst>

        ---
        Kategori: \(category)
        Källtitel: \(result.title)
        Publicerad: \(result.publishedDate ?? "okänt")
        Källa: \(result.url)

        Källmaterial:
        \(String(result.bestContent.prefix(3_500)))

        Svara ENDAST med formatet ovan. Inga kommentarer eller förklaringar.
        """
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
                    OpenRouterMessage(role: "system", content: "Du är Ikarus nyhetsredaktör. Skriv välformulerade, källbaserade nyhetsartiklar på svenska. Aktiv röst, konkret språk, inga emojis. Följ exakt det format som anges i instruktionen."),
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
        let title = value(afterAnyOf: ["RUBRIK:", "TITEL:", "TITLE:"], in: cleaned) ?? fallbackTitle
        let ingress = value(after: "INGRESS:", in: cleaned) ?? String(fallbackIngress.prefix(220))

        let content: String
        if let range = cleaned.range(of: "ARTIKEL:", options: .caseInsensitive) {
            content = String(cleaned[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            content = cleaned
        }

        return (title, ingress, content.isEmpty ? fallbackIngress : content)
    }

    private func fallbackArticle(for result: TavilyResult, category: String) -> (title: String, ingress: String, content: String) {
        let sourceText = result.bestContent
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let summary = sourceText.isEmpty ? result.content : sourceText
        let ingress = compactIngress(summary)
        let published = result.publishedDate ?? "okänt datum"
        let content = """
        Vad hände: \(String(summary.prefix(320)))

        Kontext: Nyheten kommer från \(result.title) och publicerades \(published). Ikarus har hämtat källan via Tavily och formulerar texten som en egen svensk artikel.

        Varför viktigt: Händelsen hör till \(category) och kan påverka hur läsare följer utvecklingen de närmaste dagarna.

        Konsekvens: Följderna beror på hur aktörer, marknad eller publik reagerar när mer information blir tillgänglig.

        Nästa steg: Läs källan och följ uppdateringar när fler detaljer bekräftas.
        """
        return (cleanedTitle(result.title), ingress, content)
    }

    private func value(after marker: String, in text: String) -> String? {
        guard let range = text.range(of: marker, options: .caseInsensitive) else { return nil }
        let rest = text[range.upperBound...]
        let line = rest.split(separator: "\n", maxSplits: 1).first.map(String.init) ?? ""
        let value = line.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func value(afterAnyOf markers: [String], in text: String) -> String? {
        for marker in markers {
            if let value = value(after: marker, in: text) {
                return value
            }
        }
        return nil
    }

    private func cleanedTitle(_ title: String) -> String {
        title
            .replacingOccurrences(of: "RUBRIK:", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "TITEL:", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func compactIngress(_ ingress: String) -> String {
        let cleaned = LocalResponseSanitizer.clean(ingress)
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count > 230 else { return cleaned }
        let end = cleaned.index(cleaned.startIndex, offsetBy: 230)
        return String(cleaned[..<end]).trimmingCharacters(in: .whitespacesAndNewlines) + "..."
    }

    private func normalizedArticleContent(_ content: String, fallback: String) -> String {
        let cleaned = LocalResponseSanitizer.clean(content)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return fallback }

        let replacements = [
            "What:": "Vad hände:",
            "Context:": "Kontext:",
            "Why:": "Varför viktigt:",
            "Impact:": "Konsekvens:",
            "Next:": "Nästa steg:"
        ]
        return replacements.reduce(cleaned) { partial, pair in
            partial.replacingOccurrences(of: pair.key, with: pair.value, options: .caseInsensitive)
        }
    }

    private func bestImageURL(for result: TavilyResult, responseImages: [TavilyImage]?, index: Int) -> String {
        if let image = result.bestImageURL, isUsableImageURL(image) {
            return image
        }
        let fallbackImages = responseImages ?? []
        if fallbackImages.indices.contains(index), isUsableImageURL(fallbackImages[index].url) {
            return fallbackImages[index].url
        }
        return fallbackImages.first(where: { isUsableImageURL($0.url) })?.url ?? ""
    }

    private func isUsableImageURL(_ value: String) -> Bool {
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else { return false }
        let lower = value.lowercased()
        return !lower.contains("favicon") && !lower.hasSuffix(".svg")
    }

    private func date(from value: String?) -> Date? {
        guard let value else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: value) { return date }
        return Self.dateFormatter.date(from: value)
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

private extension Array where Element == TavilyResult {
    func uniquedByURL() -> [TavilyResult] {
        var seen = Set<String>()
        var output: [TavilyResult] = []
        for result in self {
            let key = result.url.lowercased()
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            output.append(result)
        }
        return output
    }
}
