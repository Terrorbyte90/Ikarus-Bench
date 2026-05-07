import SwiftUI

struct DiscoverView: View {
    @StateObject private var newsService = NewsGenerationService.shared
    @State private var selectedCategory: NewsCategory = NewsCategory.allCategories[0]
    @State private var showFilterSheet = false
    @State private var selectedArticle: NewsArticle?
    @State private var showArticle = false
    @State private var selectedCategories: Set<String> = []
    @State private var sortByRecent = true
    @State private var isLoading = false

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    private var displayedArticles: [NewsArticle] {
        var articles = newsService.articles

        // Category filter from tabs
        if selectedCategory.id != "for-you" {
            articles = articles.filter { $0.category == selectedCategory.name }
        }

        // Additional category filters from FilterSheet
        if !selectedCategories.isEmpty {
            articles = articles.filter { selectedCategories.contains($0.category.lowercased()) }
        }

        // Sort
        return sortByRecent
            ? articles.sorted { $0.timestamp > $1.timestamp }
            : articles
    }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                header

                // Category tabs
                CategoryTabs(
                    selectedCategory: $selectedCategory,
                    categories: NewsCategory.allCategories
                )
                .padding(.bottom, 4)

                // Content
                if isLoading {
                    loadingState
                } else if displayedArticles.isEmpty {
                    emptyState
                } else {
                    articleList
                }
            }
        }
        .sheet(isPresented: $showFilterSheet) {
            FilterSheet(
                selectedCategories: $selectedCategories,
                sortByRecent: $sortByRecent
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showArticle) {
            if let article = selectedArticle {
                ArticleDetailView(article: article)
            }
        }
        .task {
            await loadArticles()
        }
        .onChange(of: selectedCategory) { _ in
            Task { await loadArticles() }
        }
        .refreshable {
            await loadArticles(forceRefresh: true)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Discover")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(textPrimary)

            Spacer()

            Button(action: { showFilterSheet = true }) {
                HStack(spacing: 5) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14))
                    if !selectedCategories.isEmpty {
                        Text("\(selectedCategories.count)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 16, height: 16)
                            .background(teal)
                            .clipShape(Circle())
                    }
                }
                .foregroundColor(teal)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(teal.opacity(0.1))
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Article List

    private var articleList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 12) {
                // First article: full card
                if let first = displayedArticles.first {
                    NewsCard(article: first) {
                        selectedArticle = first
                        showArticle = true
                    }
                }

                // Rest: compact cards
                ForEach(displayedArticles.dropFirst()) { article in
                    NewsCardCompact(article: article) {
                        selectedArticle = article
                        showArticle = true
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
    }

    // MARK: - Loading

    private var loadingState: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 12) {
                ForEach(0..<5, id: \.self) { _ in
                    skeletonCard
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var skeletonCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(hex: "E8E7E3"))
                .frame(height: 160)
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: "E8E7E3"))
                .frame(height: 14)
                .padding(.horizontal, 14)
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: "E8E7E3"))
                .frame(height: 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .opacity(0.6)
        }
        .padding(.bottom, 14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shimmering()
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "newspaper")
                .font(.system(size: 44))
                .foregroundColor(Color(hex: "D1D1D6"))
            Text("Inga nyheter här")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(textMuted)
            Text(newsService.lastError ?? "Prova en annan kategori eller dra för att uppdatera")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Load

    private func loadArticles(forceRefresh: Bool = false) async {
        isLoading = true
        await newsService.generateNews(category: selectedCategory.name, forceRefresh: forceRefresh)
        isLoading = false
    }
}

// MARK: - Article Detail

struct ArticleDetailView: View {
    let article: NewsArticle
    @Environment(\.dismiss) var dismiss

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let bg = Color(hex: "F9F9F9")

    var body: some View {
        ZStack(alignment: .top) {
            bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Hero image
                    if !article.imageUrl.isEmpty, let url = URL(string: article.imageUrl) {
                        AsyncImage(url: url) { phase in
                            if case .success(let img) = phase {
                                img.resizable().aspectRatio(contentMode: .fill)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 260)
                                    .clipped()
                            } else {
                                Color(hex: "E8E7E3").frame(height: 260)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        // Category + time
                        HStack {
                            Text(article.category)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(teal)
                                .textCase(.uppercase)
                                .tracking(0.4)
                            Spacer()
                            Text(article.timeAgoDisplay)
                                .font(.system(size: 12))
                                .foregroundColor(textFaint)
                        }

                        // Title
                        Text(article.title)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        // Ingress
                        Text(article.ingress)
                            .font(.system(size: 16))
                            .foregroundColor(textMuted)
                            .fixedSize(horizontal: false, vertical: true)

                        Divider()

                        // Content
                        Text(article.content)
                            .font(.system(size: 15))
                            .foregroundColor(textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(4)

                        // Sources
                        if !article.sources.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Källor")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(textMuted)
                                ForEach(article.sources, id: \.url) { source in
                                    HStack(spacing: 6) {
                                        Image(systemName: "link")
                                            .font(.system(size: 11))
                                            .foregroundColor(teal)
                                        Text(source.name)
                                            .font(.system(size: 13))
                                            .foregroundColor(teal)
                                    }
                                }
                            }
                            .padding(14)
                            .background(teal.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 32)
                }
            }

            // Floating close button
            HStack {
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(textPrimary)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                }
                .padding(.top, 52)
                .padding(.trailing, 16)
            }
        }
    }
}

// MARK: - Shimmer modifier

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.5), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 2)
                    .offset(x: geo.size.width * phase)
                    .animation(.linear(duration: 1.4).repeatForever(autoreverses: false), value: phase)
                }
                .clipped()
            )
            .onAppear { phase = 1 }
    }
}

extension View {
    func shimmering() -> some View {
        modifier(ShimmerModifier())
    }
}

#Preview {
    DiscoverView()
}
