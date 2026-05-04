import SwiftUI

struct DiscoverView: View {
    @StateObject private var newsService = NewsGenerationService.shared
    @State private var selectedCategory: NewsCategory = NewsCategory.allCategories.first!
    @State private var articles: [NewsArticle] = []
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Category chips
                categoryChips
                
                // Articles list
                if isLoading {
                    loadingView
                } else if articles.isEmpty {
                    emptyState
                } else {
                    articlesList
                }
            }
            .background(Theme.background)
            .navigationTitle("Utforska")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: loadArticles) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .onAppear {
            loadArticles()
        }
    }
    
    // MARK: - Category Chips
    
    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NewsCategory.allCategories) { category in
                    Button(action: {
                        selectedCategory = category
                        loadArticles()
                    }) {
                        Text(category.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(selectedCategory.id == category.id ? .white : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(selectedCategory.id == category.id ? Theme.primary : Theme.chipBackground)
                            )
                    }
                }
            }
            .padding(.horizontal, Theme.sideMargin)
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Genererar artiklar...")
                .font(.system(size: 14))
                .foregroundColor(Theme.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "newspaper")
                .font(.system(size: 48))
                .foregroundColor(Theme.textMuted)
            
            Text("Inga artiklar ännu")
                .font(.title3)
                .fontWeight(.semibold)
            
            Text("Qwen1.7B genererar nyhetsartiklar åt dig")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button(action: loadArticles) {
                Text("Generera artiklar")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Theme.primary)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Articles List
    
    private var articlesList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(articles) { article in
                    articleCard(article)
                }
            }
            .padding(.horizontal, Theme.sideMargin)
            .padding(.vertical)
        }
    }
    
    private func articleCard(_ article: NewsArticle) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text(article.category)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Theme.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.primary.opacity(0.1))
                    .clipShape(Capsule())
                
                Spacer()
                
                Text(article.timeAgoDisplay)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textMuted)
            }
            
            // Title
            Text(article.title)
                .font(Theme.headingFont(size: 17))
                .foregroundColor(Theme.textPrimary)
                .lineLimit(2)
            
            // Ingress
            Text(article.ingress)
                .font(Theme.bodyFont(size: 15))
                .foregroundColor(Theme.textSecondary)
                .lineLimit(3)
            
            // Sources
            if !article.sources.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(article.sources.indices, id: \.self) { index in
                            Text(article.sources[index].name)
                                .font(.system(size: 11))
                                .foregroundColor(Theme.textMuted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Theme.chipBackground)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Load Articles
    
    private func loadArticles() {
        isLoading = true
        
        Task {
            await newsService.generateNews(category: selectedCategory.id)
            articles = newsService.articles
            isLoading = false
        }
    }
}

#Preview {
    DiscoverView()
}
