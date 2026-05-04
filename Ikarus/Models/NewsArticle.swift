import SwiftUI

struct NewsArticle: Identifiable, Codable {
    let id: String
    let title: String
    let ingress: String
    let content: String
    let imageUrl: String
    let timestamp: Date
    let category: String
    let sources: [NewsSource]
    var isExpanded: Bool
    
    struct NewsSource: Codable {
        let name: String
        let url: String
    }
    
    init(
        id: String = UUID().uuidString,
        title: String,
        ingress: String,
        content: String,
        imageUrl: String,
        timestamp: Date = Date(),
        category: String = "Tech & Science",
        sources: [NewsSource] = [],
        isExpanded: Bool = false
    ) {
        self.id = id
        self.title = title
        self.ingress = ingress
        self.content = content
        self.imageUrl = imageUrl
        self.timestamp = timestamp
        self.category = category
        self.sources = sources
        self.isExpanded = isExpanded
    }
    
    var timeAgoDisplay: String {
        let interval = Date().timeIntervalSince(timestamp)
        if interval < 3600 {
            return "för \(Int(interval / 60)) min sedan"
        } else if interval < 86400 {
            return "för \(Int(interval / 3600)) tim sedan"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "d MMM"
            formatter.locale = Locale(identifier: "sv_SE")
            return formatter.string(from: timestamp)
        }
    }
}

struct NewsCategory: Identifiable, Hashable {
    let id: String
    let name: String
    
    static let allCategories: [NewsCategory] = [
        NewsCategory(id: "for-you", name: "För dig"),
        NewsCategory(id: "top-news", name: "Toppnyheter"),
        NewsCategory(id: "tech-science", name: "Tech & Science"),
        NewsCategory(id: "business", name: "Business"),
        NewsCategory(id: "lifestyle", name: "Lifestyle"),
        NewsCategory(id: "entertainment", name: "Entertainment"),
        NewsCategory(id: "arts-culture", name: "Arts & Culture"),
        NewsCategory(id: "sports", name: "Sports")
    ]
}
