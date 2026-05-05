import SwiftUI

struct MessageBubble: View {
    let message: Message

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let sheetBg = Color(hex: "F2F1EE")

    var body: some View {
        VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 10) {

            // Thinking steps — only for assistant
            if let steps = message.thinkingSteps, !steps.isEmpty, message.role == .assistant {
                ThinkingStepsView(steps: steps)
            }

            // Sources
            if let sources = message.sources, !sources.isEmpty, message.role == .assistant {
                sourcesView(sources)
            }

            // Content
            if message.role == .user {
                userMessage
            } else {
                assistantMessage
            }

            // Attachments
            if let attachments = message.attachments, !attachments.isEmpty {
                attachmentsRow(attachments)
            }

            // Model badge
            if let modelId = message.modelUsed, message.role == .assistant {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 10))
                        .foregroundColor(teal)
                    Text(AIModel.allModels.first { $0.id == modelId }?.name ?? modelId)
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }
            }
        }
    }

    // MARK: - User message (pill with teal bg)

    private var userMessage: some View {
        HStack {
            Spacer(minLength: 60)
            Text(message.content)
                .font(.system(size: 16))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(teal)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    // MARK: - Assistant message (plain text, no bubble)

    @ViewBuilder
    private var assistantMessage: some View {
        if message.isStreaming && message.content.isEmpty {
            // Typing indicator
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    Circle()
                        .fill(textFaint)
                        .frame(width: 6, height: 6)
                        .opacity(message.isStreaming ? 1 : 0.3)
                        .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.2), value: message.isStreaming)
                }
            }
            .padding(.vertical, 8)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(parseContent(message.content).enumerated()), id: \.offset) { _, part in
                    switch part.element {
                    case .text(let t):
                        if !t.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text(t)
                                .font(.system(size: 16))
                                .foregroundColor(textPrimary)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    case .code(let code, let lang):
                        codeBlock(code, language: lang)
                    }
                }
            }
        }
    }

    // MARK: - Code block

    private func codeBlock(_ code: String, language: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language ?? "code")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(textMuted)
                Spacer()
                Button(action: { UIPasteboard.general.string = code }) {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13))
                        .foregroundColor(textMuted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(hex: "EBEBEB"))

            Text(code)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(textPrimary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
        .background(Color(hex: "F2F1EE"))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Content parser

    enum ContentPart {
        case text(String)
        case code(String, String?)
    }

    private func parseContent(_ content: String) -> [ContentPart] {
        var parts: [ContentPart] = []
        let lines = content.components(separatedBy: "\n")
        var inCode = false
        var codeLines: [String] = []
        var codeLang: String?
        var textLines: [String] = []

        for line in lines {
            if line.hasPrefix("```") {
                if inCode {
                    if !textLines.isEmpty {
                        parts.append(.text(textLines.joined(separator: "\n")))
                        textLines = []
                    }
                    parts.append(.code(codeLines.joined(separator: "\n"), codeLang))
                    codeLines = []
                    codeLang = nil
                    inCode = false
                } else {
                    if !textLines.isEmpty {
                        parts.append(.text(textLines.joined(separator: "\n")))
                        textLines = []
                    }
                    let lang = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                    codeLang = lang.isEmpty ? nil : lang
                    inCode = true
                }
            } else if inCode {
                codeLines.append(line)
            } else {
                textLines.append(line)
            }
        }
        if !textLines.isEmpty { parts.append(.text(textLines.joined(separator: "\n"))) }
        if inCode && !codeLines.isEmpty { parts.append(.code(codeLines.joined(separator: "\n"), codeLang)) }
        return parts
    }

    // MARK: - Sources

    private func sourcesView(_ sources: [Message.Source]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Källor")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(textMuted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(sources) { source in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(source.title)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(textPrimary)
                                .lineLimit(1)
                            if let snippet = source.snippet {
                                Text(snippet)
                                    .font(.system(size: 11))
                                    .foregroundColor(textMuted)
                                    .lineLimit(2)
                            }
                        }
                        .frame(width: 150)
                        .padding(10)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 1)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(hex: "F2F1EE"))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Attachments

    private func attachmentsRow(_ attachments: [Message.Attachment]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(attachments) { att in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(hex: "E8E7E3"))
                            .frame(width: 56, height: 56)
                            .overlay(
                                Image(systemName: att.fileType.iconName)
                                    .font(.system(size: 22))
                                    .foregroundColor(textMuted)
                            )
                        Text(att.fileName)
                            .font(.system(size: 10))
                            .foregroundColor(textMuted)
                            .lineLimit(1)
                            .frame(width: 56)
                    }
                }
            }
        }
    }
}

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
        VStack(spacing: 12) {
            MessageBubble(message: Message(role: .user, content: "Vad är SwiftUI?"))
            MessageBubble(message: Message(
                role: .assistant,
                content: "SwiftUI är Apples moderna ramverk för att bygga användargränssnitt.\n\n```swift\nstruct ContentView: View {\n    var body: some View {\n        Text(\"Hej!\")\n    }\n}\n```",
                thinkingSteps: [
                    Message.ThinkingStep(title: "Analyserar frågan", isComplete: true),
                    Message.ThinkingStep(title: "Formulerar svar", isComplete: true)
                ]
            ))
        }
        .padding(16)
    }
    .background(Color(hex: "F9F9F9"))
}
