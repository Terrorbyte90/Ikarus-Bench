import SwiftUI

// MARK: - ConversationalMessage
/// Renders messages in a natural conversational style (like Claude Code)
/// No bubbles, just text flow with status indicators for what the AI is doing/has done.
struct ConversationalMessage: View {
    let message: Message
    @State private var copiedMessage = false
    @State private var copiedCode = false

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let bg = Color(hex: "F9F9F9")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if message.role == .user {
                // User message: conversational text on the right
                HStack(spacing: 12) {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(message.content)
                            .font(.system(size: 16, weight: .regular))
                            .foregroundColor(textPrimary)
                            .lineSpacing(5)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: 300, alignment: .trailing)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            } else {
                // Assistant message: conversational text on the left with status indicators
                VStack(alignment: .leading, spacing: 10) {
                    // Show what the AI is doing (if streaming)
                    if message.isStreaming && message.content.isEmpty {
                        assistantStatusIndicator()
                    }

                    // Main content
                    if !message.content.isEmpty {
                        contentView(for: message.content)
                    }

                    // Show what was accomplished (after streaming, with model info)
                    if !message.isStreaming && !message.content.isEmpty {
                        if let modelId = message.modelUsed {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(teal)
                                Text(AIModel.model(by: modelId)?.name ?? modelId)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(textMuted)
                                if let cost = message.responseCost {
                                    Text("$\(String(format: "%.4f", cost))")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(teal)
                                }
                                Spacer()
                                Button {
                                    copyToPasteboard(message.content)
                                    copiedMessage = true
                                } label: {
                                    Image(systemName: copiedMessage ? "checkmark" : "doc.on.doc")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(copiedMessage ? teal : textFaint)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }

    // MARK: - Status Indicator
    /// Shows animated status while the AI is working
    @ViewBuilder
    private func assistantStatusIndicator() -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<3) { i in
                    Circle()
                        .fill(textFaint)
                        .frame(width: 4, height: 4)
                        .opacity(1)
                        .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.2), value: message.isStreaming)
                }
            }
            Text("Analyserar...")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(textMuted)
        }
    }

    // MARK: - Content View
    /// Renders the parsed markdown content conversationally
    @ViewBuilder
    private func contentView(for content: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(parseContent(content).enumerated()), id: \.offset) { _, part in
                switch part {
                case .text(let t):
                    ForEach(Array(parseMarkdownBlocks(t).enumerated()), id: \.offset) { _, block in
                        markdownBlock(block)
                    }
                case .code(let code, let lang):
                    codeBlock(code, language: lang)
                }
            }
        }
    }

    // MARK: - Markdown Parsing
    enum ContentPart {
        case text(String)
        case code(String, String?)
    }

    enum MarkdownBlock {
        case heading(String, Int)
        case bullet(String, Int)
        case task(String, Bool, Int)
        case ordered(String, String)
        case quote(String)
        case paragraph(String)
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

    private func parseMarkdownBlocks(_ text: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            blocks.append(.paragraph(paragraph.joined(separator: "\n")))
            paragraph.removeAll()
        }

        let lines = text.components(separatedBy: "\n")
        var index = 0

        while index < lines.count {
            let rawLine = lines[index]
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                flushParagraph()
            } else if line == "---" || line == "***" {
                flushParagraph()
            } else if line.hasPrefix("> ") {
                flushParagraph()
                blocks.append(.quote(String(line.dropFirst(2))))
            } else if rawLine.hasPrefix("  - [ ] ") || rawLine.hasPrefix("  * [ ] ") {
                flushParagraph()
                blocks.append(.task(String(rawLine.dropFirst(8)), false, 1))
            } else if rawLine.hasPrefix("  - [x] ") || rawLine.hasPrefix("  * [x] ") || rawLine.hasPrefix("  - [X] ") || rawLine.hasPrefix("  * [X] ") {
                flushParagraph()
                blocks.append(.task(String(rawLine.dropFirst(8)), true, 1))
            } else if line.hasPrefix("- [ ] ") || line.hasPrefix("* [ ] ") {
                flushParagraph()
                blocks.append(.task(String(line.dropFirst(6)), false, 0))
            } else if line.hasPrefix("- [x] ") || line.hasPrefix("* [x] ") || line.hasPrefix("- [X] ") || line.hasPrefix("* [X] ") {
                flushParagraph()
                blocks.append(.task(String(line.dropFirst(6)), true, 0))
            } else if rawLine.hasPrefix("  - ") || rawLine.hasPrefix("  * ") {
                flushParagraph()
                blocks.append(.bullet(String(rawLine.dropFirst(4)), 1))
            } else if line.hasPrefix("### ") {
                flushParagraph()
                blocks.append(.heading(String(line.dropFirst(4)), 3))
            } else if line.hasPrefix("## ") {
                flushParagraph()
                blocks.append(.heading(String(line.dropFirst(3)), 2))
            } else if line.hasPrefix("# ") {
                flushParagraph()
                blocks.append(.heading(String(line.dropFirst(2)), 1))
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                flushParagraph()
                blocks.append(.bullet(String(line.dropFirst(2)), 0))
            } else if let dot = line.firstIndex(of: "."),
                      line[..<dot].allSatisfy({ $0.isNumber }),
                      line.distance(from: line.startIndex, to: dot) <= 2 {
                flushParagraph()
                let marker = String(line[...dot])
                let body = line[line.index(after: dot)...].trimmingCharacters(in: .whitespaces)
                blocks.append(.ordered(marker, body))
            } else {
                paragraph.append(rawLine)
            }
            index += 1
        }

        flushParagraph()
        return blocks
    }

    @ViewBuilder
    private func markdownBlock(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let text, let level):
            Text(text)
                .font(.system(size: headingSize(level), weight: level <= 2 ? .bold : .semibold))
                .foregroundColor(textPrimary)
                .padding(.top, level <= 2 ? 8 : 4)
                .padding(.bottom, 2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        case .bullet(let text, let level):
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(level == 0 ? "•" : "◦")
                    .font(.system(size: level == 0 ? 16 : 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 10, alignment: .center)
                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(textPrimary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, CGFloat(level) * 18)
            .padding(.vertical, 1)
        case .task(let text, let checked, let level):
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(checked ? teal : textFaint)
                    .frame(width: 16, alignment: .center)
                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(textPrimary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, CGFloat(level) * 18)
            .padding(.vertical, 1)
        case .ordered(let marker, let text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(marker)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 22, alignment: .trailing)
                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(textPrimary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(teal.opacity(0.4))
                    .frame(width: 3)
                Text(text)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(textPrimary.opacity(0.8))
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
            .padding(.leading, 2)
        case .paragraph(let text):
            Text(text)
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(textPrimary)
                .lineSpacing(5)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level {
        case 1: return 20
        case 2: return 18
        default: return 16
        }
    }

    // MARK: - Code Block
    private func codeBlock(_ code: String, language: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language ?? "code")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(textMuted)
                Spacer()
                Button {
                    copyToPasteboard(code)
                    copiedCode = true
                } label: {
                    Image(systemName: copiedCode ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 13, weight: copiedCode ? .semibold : .regular))
                        .foregroundColor(copiedCode ? teal : textMuted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(hex: "EBEBEB"))

            Text(code)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(textPrimary)
                .textSelection(.enabled)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .background(Color(hex: "F2F1EE"))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Helpers
    private func copyToPasteboard(_ value: String) {
        UIPasteboard.general.string = value
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            copiedMessage = false
            copiedCode = false
        }
    }
}

// MARK: - Preview
#Preview {
    ScrollView {
        VStack(spacing: 16) {
            ConversationalMessage(message: Message(role: .user, content: "Hitta buggar i denna SwiftUI-vyn och beskriv dem"))

            ConversationalMessage(message: Message(
                role: .assistant,
                content: "Jag analyserade din SwiftUI-vy och hittade några potentiella buggar:\n\n**1. Memory leak i onAppear**\nDu skapar en Timer utan att rensa det upp:\n\n```swift\nupdateTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in\n    updateMemoryUsage()\n}\n```\n\n**Lösning:** Lägg till rensning i onDisappear.\n\n**2. State mutation race condition**\nDu uppdaterar @State från flera threads utan @MainActor.\n\nDet är svårt att ge exakt fix utan att se hela vyn, men dessa är de huvudsakliga problemen.",
                modelUsed: "qwen3.6-plus"
            ))
        }
        .padding(16)
    }
    .background(Color(hex: "F9F9F9"))
}
