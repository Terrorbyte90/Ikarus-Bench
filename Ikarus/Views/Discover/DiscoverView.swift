import SwiftUI

struct DiscoverView: View {
    @StateObject private var newsService = NewsGenerationService.shared
    @State private var selectedCategory: NewsCategory = NewsCategory.allCategories.first ?? NewsCategory(id: "for-you", name: "För dig")
    @State private var showFilterSheet = false
    @State private var selectedArticle: NewsArticle?
    @State private var showArticle = false
    @State private var selectedCategories: Set<String> = []
    @State private var sortByRecent = true
    @State private var isLoading = false
    @Environment(\.colorScheme) private var colorScheme

    private let teal = Color(hex: "2A7A7F")
    private var bg: Color { colorScheme == .dark ? Color(hex: "111111") : Color(hex: "F9F9F9") }
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private var skeletonFill: Color { colorScheme == .dark ? Color(hex: "2C2C2E") : Color(hex: "E8E7E3") }
    private var cardBg: Color { colorScheme == .dark ? Color(hex: "1C1C1E") : .white }

    private var displayedArticles: [NewsArticle] {
        var articles = newsService.articles

        // Category filter from tabs
        if selectedCategory.id != "for-you" {
            articles = articles.filter { $0.category == selectedCategory.name }
        }

        // Additional category filters from FilterSheet
        // selectedCategories holds category IDs (e.g. "tech-science"), so we
        // map the article's category name back to its ID for comparison.
        if !selectedCategories.isEmpty {
            articles = articles.filter { article in
                let articleCategoryId = NewsCategory.allCategories
                    .first { $0.name == article.category }?.id
                    ?? article.category.lowercased().replacingOccurrences(of: " ", with: "-")
                return selectedCategories.contains(articleCategoryId)
            }
        }

        // Sort
        return sortByRecent
            ? articles.sorted { $0.timestamp > $1.timestamp }
            : articles
    }

    var body: some View {
        NavigationStack {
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
            .task {
                await loadArticles()
            }
            .onChange(of: selectedCategory) { _, _ in
                Task { await loadArticles() }
            }
            .refreshable {
                await loadArticles(forceRefresh: true)
            }
            .navigationDestination(isPresented: $showArticle) {
                if let article = selectedArticle {
                    ArticleDetailView(article: article)
                }
            }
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
                skeletonFullCard
                ForEach(0..<4, id: \.self) { _ in
                    skeletonCompactCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
        }
    }

    private var skeletonFullCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 0)
                .fill(skeletonFill)
                .frame(height: 180)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(skeletonFill)
                        .frame(width: 80, height: 10)
                    Spacer()
                    RoundedRectangle(cornerRadius: 4)
                        .fill(skeletonFill)
                        .frame(width: 50, height: 10)
                }
                RoundedRectangle(cornerRadius: 6)
                    .fill(skeletonFill)
                    .frame(height: 16)
                RoundedRectangle(cornerRadius: 6)
                    .fill(skeletonFill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 16)
                    .opacity(0.7)
                RoundedRectangle(cornerRadius: 6)
                    .fill(skeletonFill)
                    .frame(maxWidth: 200)
                    .frame(height: 12)
                    .opacity(0.5)
            }
            .padding(14)
        }
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0 : 0.04), radius: 8, x: 0, y: 2)
        .shimmering()
    }

    private var skeletonCompactCard: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(skeletonFill)
                .frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 7) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(skeletonFill)
                    .frame(width: 60, height: 10)
                RoundedRectangle(cornerRadius: 5)
                    .fill(skeletonFill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 13)
                RoundedRectangle(cornerRadius: 5)
                    .fill(skeletonFill)
                    .frame(maxWidth: 140)
                    .frame(height: 13)
                    .opacity(0.6)
                RoundedRectangle(cornerRadius: 4)
                    .fill(skeletonFill)
                    .frame(width: 45, height: 10)
                    .opacity(0.4)
            }
            Spacer()
        }
        .padding(12)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0 : 0.03), radius: 6, x: 0, y: 1)
        .shimmering()
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: newsService.lastError != nil ? "exclamationmark.triangle" : "newspaper")
                .font(.system(size: 44))
                .foregroundColor(newsService.lastError != nil ? Color(hex: "F0A500").opacity(0.7) : Color(hex: "D1D1D6"))
            Text(newsService.lastError != nil ? "Kunde inte hämta nyheter" : "Inga nyheter här")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(textMuted)
            Text(newsService.lastError ?? "Prova en annan kategori eller dra ner för att uppdatera")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            if newsService.lastError != nil {
                Button(action: {
                    Task { await loadArticles(forceRefresh: true) }
                }) {
                    Text("Försök igen")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 9)
                        .background(teal)
                        .clipShape(Capsule())
                }
            }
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
    @Environment(\.colorScheme) private var colorScheme

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private var bg: Color { colorScheme == .dark ? Color(hex: "111111") : Color(hex: "F9F9F9") }
    private var titleColor: Color { colorScheme == .dark ? Color(hex: "E5E5EA") : Color(hex: "1A1A1A") }
    private var contentColor: Color { colorScheme == .dark ? Color(hex: "D1D1D6") : Color(hex: "1A1A1A") }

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
                            .foregroundColor(titleColor)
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
                            .foregroundColor(contentColor)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(4)

                        // Sources
                        if !article.sources.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Källor")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(textMuted)
                                ForEach(article.sources, id: \.url) { source in
                                    if let url = URL(string: source.url) {
                                        Link(destination: url) {
                                            HStack(spacing: 6) {
                                                Image(systemName: "arrow.up.right.square")
                                                    .font(.system(size: 11))
                                                    .foregroundColor(teal)
                                                Text(source.name)
                                                    .font(.system(size: 13))
                                                    .foregroundColor(teal)
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                            }
                                        }
                                    } else {
                                        HStack(spacing: 6) {
                                            Image(systemName: "link")
                                                .font(.system(size: 11))
                                                .foregroundColor(teal)
                                            Text(source.name)
                                                .font(.system(size: 13))
                                                .foregroundColor(teal)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                        }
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
        }
        .navigationBarBackButtonHidden(false)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Shimmer modifier

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shimmerColor = colorScheme == .dark
            ? Color.white.opacity(0.08)
            : Color.white.opacity(0.55)

        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, shimmerColor, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 2)
                    .offset(x: geo.size.width * (phase - 1))
                    .animation(.linear(duration: 1.5).repeatForever(autoreverses: false), value: phase)
                }
                .clipped()
            )
            .onAppear {
                guard phase == -1 else { return }
                phase = 2
            }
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
