import Foundation

// MARK: - ConversationExporter
@MainActor
final class ConversationExporter: ObservableObject {
    static let shared = ConversationExporter()

    private init() {}

    // MARK: - Export conversation as Markdown
    func exportAsMarkdown(messages: [Message], title: String = "Code Conversation") -> String {
        var markdown = "# \(title)\n\n"
        markdown += "**Exported:** \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n\n"
        markdown += "---\n\n"

        for message in messages {
            let role = message.role == .user ? "👤 You" : "🤖 AI"
            markdown += "## \(role)\n\n"

            if message.role == .assistant {
                if let steps = message.thinkingSteps, !steps.isEmpty {
                    markdown += "**Thinking Steps:**\n"
                    for step in steps {
                        markdown += "- \(step.title)\n"
                    }
                    markdown += "\n"
                }
            }

            markdown += message.content + "\n\n"

            if let model = message.modelUsed {
                markdown += "*Model: \(model)*\n\n"
            }

            markdown += "---\n\n"
        }

        return markdown
    }

    // MARK: - Export as formatted text
    func exportAsPlainText(messages: [Message], title: String = "Code Conversation") -> String {
        var text = "\(title)\n"
        text += String(repeating: "=", count: title.count) + "\n\n"
        text += "Exported: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n\n"

        for message in messages {
            let role = message.role == .user ? "YOU" : "AI"
            text += "[\(role)]\n"
            text += message.content + "\n"
            text += "\n"
        }

        return text
    }

    // MARK: - Export as JSON
    func exportAsJSON(messages: [Message], title: String = "Code Conversation") -> String {
        let exportData: [String: Any] = [
            "title": title,
            "exported": DateFormatter.iso8601.string(from: Date()),
            "messageCount": messages.count,
            "messages": messages.map { message in
                [
                    "role": message.role.rawValue,
                    "content": message.content,
                    "model": message.modelUsed ?? "unknown",
                    "timestamp": DateFormatter.iso8601.string(from: message.timestamp),
                    "thinkingSteps": message.thinkingSteps?.map { $0.title } ?? []
                ]
            }
        ]

        if let jsonData = try? JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted) {
            return String(data: jsonData, encoding: .utf8) ?? ""
        }
        return ""
    }

    // MARK: - Get exportable content with format
    func getExportContent(messages: [Message], format: ExportFormat, title: String) -> String {
        switch format {
        case .markdown:
            return exportAsMarkdown(messages: messages, title: title)
        case .plainText:
            return exportAsPlainText(messages: messages, title: title)
        case .json:
            return exportAsJSON(messages: messages, title: title)
        }
    }

    // MARK: - Export formats
    enum ExportFormat: String, CaseIterable {
        case markdown = "Markdown"
        case plainText = "Plain Text"
        case json = "JSON"

        var fileExtension: String {
            switch self {
            case .markdown: return ".md"
            case .plainText: return ".txt"
            case .json: return ".json"
            }
        }
    }

    // MARK: - Create shareable link text
    func createShareableText(messages: [Message]) -> String {
        let userMessages = messages.filter { $0.role == .user }
        let assistantResponses = messages.filter { $0.role == .assistant }

        let summary = """
        **Conversation Summary**
        - Total messages: \(messages.count)
        - User questions: \(userMessages.count)
        - AI responses: \(assistantResponses.count)
        - Conversation time: \(formatConversationDuration(messages))

        **Topics discussed:**
        \(extractTopics(from: userMessages))
        """

        return summary
    }

    // MARK: - Helper methods
    private func formatConversationDuration(_ messages: [Message]) -> String {
        guard let firstMsg = messages.first, let lastMsg = messages.last else { return "N/A" }

        let duration = lastMsg.timestamp.timeIntervalSince(firstMsg.timestamp)
        let minutes = Int(duration / 60)

        if minutes < 1 {
            return "< 1 minute"
        } else if minutes < 60 {
            return "\(minutes) minutes"
        } else {
            let hours = minutes / 60
            return "\(hours)h \(minutes % 60)m"
        }
    }

    private func extractTopics(from messages: [Message]) -> String {
        let keywords = messages
            .flatMap { $0.content.components(separatedBy: .whitespaces) }
            .filter { $0.count > 5 }
            .prefix(5)
            .joined(separator: ", ")

        return keywords.isEmpty ? "General code discussion" : keywords
    }
}

// MARK: - DateFormatter extension
extension DateFormatter {
    static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}
