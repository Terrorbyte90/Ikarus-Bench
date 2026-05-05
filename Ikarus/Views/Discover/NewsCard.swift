import SwiftUI

struct NewsCard: View {
    let article: NewsArticle
    var onTap: (() -> Void)? = nil

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        Button(action: { onTap?() }) {
            VStack(alignment: .leading, spacing: 0) {
                // Image
                if !article.imageUrl.isEmpty, let url = URL(string: article.imageUrl) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img):
                            img
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 180)
                                .clipped()
                        default:
                            imagePlaceholder
                        }
                    }
                } else {
                    imagePlaceholder
                }

                // Text content
                VStack(alignment: .leading, spacing: 8) {
                    // Category + time
                    HStack {
                        Text(article.category)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(teal)
                            .textCase(.uppercase)
                            .tracking(0.4)
                        Spacer()
                        Text(article.timeAgoDisplay)
                            .font(.system(size: 11))
                            .foregroundColor(textFaint)
                    }

                    Text(article.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(textPrimary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(article.ingress)
                        .font(.system(size: 14))
                        .foregroundColor(textMuted)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    // Sources
                    if !article.sources.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "link")
                                .font(.system(size: 10))
                                .foregroundColor(textFaint)
                            Text(article.sources.prefix(2).map(\.name).joined(separator: ", "))
                                .font(.system(size: 11))
                                .foregroundColor(textFaint)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(14)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    private var imagePlaceholder: some View {
        ZStack {
            Rectangle()
                .fill(Color(hex: "F2F1EE"))
                .frame(height: 180)
            Image(systemName: "photo")
                .font(.system(size: 32))
                .foregroundColor(Color(hex: "D1D1D6"))
        }
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 16, style: .continuous))
    }
}

// MARK: - Compact variant (horizontal list)
struct NewsCardCompact: View {
    let article: NewsArticle
    var onTap: (() -> Void)? = nil

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        Button(action: { onTap?() }) {
            HStack(spacing: 12) {
                // Thumbnail
                Group {
                    if !article.imageUrl.isEmpty, let url = URL(string: article.imageUrl) {
                        AsyncImage(url: url) { phase in
                            if case .success(let img) = phase {
                                img.resizable().aspectRatio(contentMode: .fill)
                            } else {
                                Color(hex: "F2F1EE")
                            }
                        }
                    } else {
                        Color(hex: "F2F1EE")
                    }
                }
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(article.category)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(teal)
                        .textCase(.uppercase)
                        .tracking(0.3)

                    Text(article.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(textPrimary)
                        .lineLimit(3)

                    Text(article.timeAgoDisplay)
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }

                Spacer()
            }
            .padding(12)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 12) {
            NewsCard(article: NewsArticle(
                title: "Apple släpper ny AI-modell som kör helt på enheten",
                ingress: "Apple Intelligence får en kraftfull uppgradering med en ny on-device-modell som inte skickar data till molnet.",
                content: "",
                imageUrl: "",
                category: "Tech & Science"
            ))
            NewsCardCompact(article: NewsArticle(
                title: "Marknaden stänger på rekordnivå",
                ingress: "",
                content: "",
                imageUrl: "",
                category: "Business"
            ))
        }
        .padding(16)
    }
    .background(Color(hex: "F9F9F9"))
}
