import SwiftUI

struct Thread: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    var preview: String
    var timestamp: Date
    var messages: [Message]
    var isCodeThread: Bool
    var repoName: String?
    var branchName: String?
    var hasDeepResearch: Bool
    var isPushed: Bool
    
    init(
        id: String = UUID().uuidString,
        title: String,
        preview: String,
        timestamp: Date = Date(),
        messages: [Message] = [],
        isCodeThread: Bool = false,
        repoName: String? = nil,
        branchName: String? = nil,
        hasDeepResearch: Bool = false,
        isPushed: Bool = false
    ) {
        self.id = id
        self.title = title
        self.preview = preview
        self.timestamp = timestamp
        self.messages = messages
        self.isCodeThread = isCodeThread
        self.repoName = repoName
        self.branchName = branchName
        self.hasDeepResearch = hasDeepResearch
        self.isPushed = isPushed
    }
    
    var timeAgoDisplay: String {
        let interval = Date().timeIntervalSince(timestamp)
        if interval < 60 {
            return "1m"
        } else if interval < 3600 {
            return "\(Int(interval / 60))m"
        } else if interval < 86400 {
            return "\(Int(interval / 3600))h"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "d MMM"
            formatter.locale = Locale(identifier: "sv_SE")
            return formatter.string(from: timestamp)
        }
    }
    
    static func == (lhs: Thread, rhs: Thread) -> Bool {
        lhs.id == rhs.id
    }
}
