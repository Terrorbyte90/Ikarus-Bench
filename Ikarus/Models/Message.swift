import SwiftUI

struct Message: Identifiable, Codable, Equatable {
    let id: String
    let role: Role
    var content: String
    var timestamp: Date
    var thinkingSteps: [ThinkingStep]?
    var attachments: [Attachment]?
    var sources: [Source]?
    var isStreaming: Bool
    var modelUsed: String?
    var responseCost: Double?
    
    enum Role: String, Codable, Equatable {
        case user
        case assistant
        case system
    }
    
    struct ThinkingStep: Identifiable, Codable, Equatable {
        let id: String
        let title: String
        var isComplete: Bool
        var isAnimating: Bool
        
        init(id: String = UUID().uuidString, title: String, isComplete: Bool = true, isAnimating: Bool = false) {
            self.id = id
            self.title = title
            self.isComplete = isComplete
            self.isAnimating = isAnimating
        }
    }
    
    struct Attachment: Identifiable, Codable, Equatable {
        let id: String
        let fileName: String
        let fileType: FileType
        let thumbnailURL: String?
        
        enum FileType: String, Codable {
            case image
            case document
            case code
            case other
        }
        
        init(id: String = UUID().uuidString, fileName: String, fileType: FileType, thumbnailURL: String? = nil) {
            self.id = id
            self.fileName = fileName
            self.fileType = fileType
            self.thumbnailURL = thumbnailURL
        }
    }
    
    struct Source: Identifiable, Codable, Equatable {
        let id: String
        let title: String
        let url: String
        let snippet: String?
        
        init(id: String = UUID().uuidString, title: String, url: String, snippet: String? = nil) {
            self.id = id
            self.title = title
            self.url = url
            self.snippet = snippet
        }
    }
    
    init(
        id: String = UUID().uuidString,
        role: Role,
        content: String,
        timestamp: Date = Date(),
        thinkingSteps: [ThinkingStep]? = nil,
        attachments: [Attachment]? = nil,
        sources: [Source]? = nil,
        isStreaming: Bool = false,
        modelUsed: String? = nil,
        responseCost: Double? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.thinkingSteps = thinkingSteps
        self.attachments = attachments
        self.sources = sources
        self.isStreaming = isStreaming
        self.modelUsed = modelUsed
        self.responseCost = responseCost
    }
    
    static func == (lhs: Message, rhs: Message) -> Bool {
        lhs.id == rhs.id
    }
}
