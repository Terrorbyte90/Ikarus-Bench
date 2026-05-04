import SwiftUI

struct MessageBubble: View {
    let message: Message
    
    var body: some View {
        VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 8) {
            // Thinking steps (only for assistant)
            if let steps = message.thinkingSteps, !steps.isEmpty, message.role == .assistant {
                ThinkingStepsView(steps: steps)
            }
            
            // Sources (only for assistant)
            if let sources = message.sources, !sources.isEmpty, message.role == .assistant {
                sourcesView(sources)
            }
            
            // Message content
            HStack(alignment: .bottom, spacing: 8) {
                if message.role == .assistant {
                    assistantAvatar
                }
                
                VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                    if message.role == .user {
                        userBubble
                    } else {
                        assistantContent
                    }
                }
                
                if message.role == .user {
                    userAvatar
                }
            }
            
            // Attachments
            if let attachments = message.attachments, !attachments.isEmpty {
                attachmentsView(attachments)
            }
            
            // Model used badge
            if let modelId = message.modelUsed, message.role == .assistant {
                Text(modelDisplayName(modelId))
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textMuted)
                    .padding(.leading, 4)
            }
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - User Bubble
    
    private var userBubble: some View {
        Text(message.content)
            .font(Theme.bodyFont(size: 16))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.primary)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
    
    // MARK: - Assistant Content
    
    @ViewBuilder
    private var assistantContent: some View {
        if message.isStreaming && message.content.isEmpty {
            loadingIndicator
        } else {
            formattedContent
        }
    }
    
    @ViewBuilder
    private var formattedContent: some View {
        let parts = parseContent(message.content)
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                switch part.element {
                case .text(let text):
                    Text(text)
                        .font(Theme.bodyFont(size: 16))
                        .foregroundColor(Theme.textPrimary)
                        .textSelection(.enabled)
                case .code(let code, let language):
                    codeBlock(code, language: language)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Code Block
    
    private func codeBlock(_ code: String, language: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Language header
            HStack {
                Text(language ?? "code")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(Theme.textMuted)
                
                Spacer()
                
                Button(action: {
                    UIPasteboard.general.string = code
                }) {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.textMuted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            
            // Code content
            Text(code)
                .font(Theme.monospaceFont(size: 14))
                .foregroundColor(Theme.textPrimary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
        .background(Color(.systemGray6).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    // MARK: - Content Parser
    
    enum ContentPart {
        case text(String)
        case code(String, String?)
    }
    
    private func parseContent(_ content: String) -> [ContentPart] {
        var parts: [ContentPart] = []
        let lines = content.components(separatedBy: "\n")
        var inCodeBlock = false
        var codeContent = ""
        var codeLanguage: String?
        
        for line in lines {
            if line.hasPrefix("```") {
                if inCodeBlock {
                    // End of code block
                    parts.append(.code(codeContent.trimmingCharacters(in: .newlines), codeLanguage))
                    codeContent = ""
                    codeLanguage = nil
                    inCodeBlock = false
                } else {
                    // Start of code block
                    let language = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                    codeLanguage = language.isEmpty ? nil : language
                    inCodeBlock = true
                }
            } else if inCodeBlock {
                codeContent += line + "\n"
            } else {
                // Regular text - check for inline code
                parts.append(.text(line))
            }
        }
        
        // Handle unclosed code block
        if inCodeBlock && !codeContent.isEmpty {
            parts.append(.code(codeContent.trimmingCharacters(in: .newlines), codeLanguage))
        }
        
        return parts
    }
    
    // MARK: - Sources View
    
    private func sourcesView(_ sources: [Message.Source]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Källor")
                .font(Theme.headingFont(size: 14))
                .foregroundColor(Theme.textSecondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(sources) { source in
                        sourceCard(source)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.thinkingBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    private func sourceCard(_ source: Message.Source) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(source.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.textPrimary)
                .lineLimit(1)
            
            if let snippet = source.snippet {
                Text(snippet)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textMuted)
                    .lineLimit(2)
            }
        }
        .frame(width: 160)
        .padding(10)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Attachments View
    
    private func attachmentsView(_ attachments: [Message.Attachment]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(attachments) { attachment in
                    attachmentThumbnail(attachment)
                }
            }
        }
        .padding(.leading, 4)
    }
    
    private func attachmentThumbnail(_ attachment: Message.Attachment) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.attachmentBackground)
                    .frame(width: 60, height: 60)
                
                Image(systemName: attachment.fileType.iconName)
                    .font(.system(size: 24))
                    .foregroundColor(Theme.textMuted)
            }
            
            Text(attachment.fileName)
                .font(.system(size: 10))
                .foregroundColor(Theme.textMuted)
                .lineLimit(1)
                .frame(width: 60)
        }
    }
    
    // MARK: - Avatars
    
    private var assistantAvatar: some View {
        ZStack {
            Circle()
                .fill(Theme.avatarBackground)
                .frame(width: 32, height: 32)
            
            Image(systemName: "sparkles")
                .font(.system(size: 14))
                .foregroundColor(Theme.primary)
        }
    }
    
    private var userAvatar: some View {
        ZStack {
            Circle()
                .fill(Theme.primary)
                .frame(width: 32, height: 32)
            
            Image(systemName: "person.fill")
                .font(.system(size: 14))
                .foregroundColor(.white)
        }
    }
    
    // MARK: - Loading Indicator
    
    private var loadingIndicator: some View {
        HStack(spacing: 8) {
            ProgressView()
                .scaleEffect(0.8)
            
            Text("Ikarus tänker...")
                .font(.system(size: 14))
                .foregroundColor(Theme.textMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
    
    // MARK: - Helpers
    
    private func modelDisplayName(_ modelId: String) -> String {
        AIModel.allModels.first { $0.id == modelId }?.name ?? modelId
    }
}

// MARK: - FileType Extension
extension Message.Attachment.FileType {
    var iconName: String {
        switch self {
        case .image: return "photo"
        case .document: return "doc"
        case .code: return "chevron.left.forwardslash.chevron.right"
        case .other: return "paperclip"
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 16) {
            MessageBubble(message: Message(
                role: .user,
                content: "Hej, kan du hjälpa mig med Swift?"
            ))
            
            MessageBubble(message: Message(
                role: .assistant,
                content: "Självklart! Här är ett exempel:\n\n```swift\nstruct ContentView: View {\n    var body: some View {\n        Text(\"Hej världen!\")\n    }\n}\n```\n\nVad vill du veta mer om?",
                thinkingSteps: [
                    Message.ThinkingStep(title: "Analyserar frågan"),
                    Message.ThinkingStep(title: "Hittar relevant information"),
                    Message.ThinkingStep(title: "Formulerar svar")
                ]
            ))
        }
        .padding()
    }
    .background(Theme.background)
}
