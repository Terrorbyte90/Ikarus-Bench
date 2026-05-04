import Foundation

@MainActor
class NewsGenerationService: ObservableObject {
    static let shared = NewsGenerationService()
    
    @Published var isGenerating: Bool = false
    @Published var articles: [NewsArticle] = []
    
    private init() {}
    
    func generateNews(category: String) async {
        isGenerating = true
        
        do {
            // Step 1: Search Tavily for news in category
            let tavilyResults = try await TavilyService.shared.searchForNews(
                query: category,
                category: category
            )
            
            // Step 2: Use Qwen1.7B to generate articles in "What, Context, Why, Impact, Next" format
            var newArticles: [NewsArticle] = []
            
            for result in tavilyResults.prefix(6) {
                let prompt = """
                Skriv en nyhetsartikel baserad på följande information.
                Använd strukturen: What, Context, Why, Impact, Next.
                
                Titel: \(result.title)
                Innehåll: \(result.content)
                Källa: \(result.url)
                
                Skriv artikeln på svenska. Max 3-4 rader för ingressen.
                """
                
                let content = await LocalModelService.shared.generateResponse(
                    prompt: prompt,
                    maxTokens: 1024
                )
                
                let article = NewsArticle(
                    title: result.title,
                    ingress: String(result.content.prefix(200)),
                    content: content,
                    imageUrl: "https://picsum.photos/seed/\(UUID().uuidString)/800/450",
                    category: category,
                    sources: [NewsArticle.NewsSource(name: result.title, url: result.url)]
                )
                newArticles.append(article)
            }
            
            articles = newArticles
        } catch {
            print("News generation error: \(error)")
        }
        
        isGenerating = false
    }
}
