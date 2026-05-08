import SwiftUI

struct MessageBubble: View {
    let message: Message
    @State private var showAttachmentList = false
    @State private var copiedMessage = false
    @State private var copiedCode = false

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

            // Model badge
            if let modelId = message.modelUsed, message.role == .assistant {
                responseToolbar(modelId: modelId)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }

    // MARK: - User message (pill with teal bg)

    private var userMessage: some View {
        HStack {
            Spacer(minLength: 60)

            VStack(alignment: .trailing, spacing: 8) {
                if !message.content.isEmpty {
                    Text(message.content)
                        .font(.system(size: 16))
                        .foregroundColor(textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let attachments = message.attachments, !attachments.isEmpty {
                    attachmentPill(attachments)
                    if showAttachmentList {
                        attachmentDropdown(attachments)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [Color.white, Color(hex: "F3F1EC")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.8), lineWidth: 0.8)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.045), radius: 14, x: 0, y: 6)
        }
    }

    // MARK: - Assistant message (plain text, no bubble)

    @ViewBuilder
    private var assistantMessage: some View {
        if message.isStreaming && message.content.isEmpty {
            // Show thinking steps instead of static dots
            if let steps = message.thinkingSteps, !steps.isEmpty {
                ThinkingStepsView(steps: steps)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(assistantBubbleBackground)
                    .overlay(assistantBubbleStroke)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 5)
            } else {
                // Fallback: show animated dots while waiting for thinking labels
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Circle()
                            .fill(textFaint)
                            .frame(width: 6, height: 6)
                            .opacity(message.isStreaming ? 1 : 0.3)
                            .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.2), value: message.isStreaming)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(assistantBubbleBackground)
                .overlay(assistantBubbleStroke)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 5)
            }
        } else if message.isStreaming {
            Text(message.content)
                .font(.system(size: 16, weight: .regular, design: .default))
                .foregroundColor(textPrimary)
                .lineSpacing(7)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(assistantBubbleBackground)
                .overlay(assistantBubbleStroke)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 5)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(parseContent(message.content).enumerated()), id: \.offset) { _, part in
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
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(assistantBubbleBackground)
            .overlay(assistantBubbleStroke)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 5)
        }
    }

    private var assistantBubbleBackground: some View {
        LinearGradient(
            colors: [
                Color.white.opacity(0.96),
                Color(hex: "F7F6F2").opacity(0.92)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var assistantBubbleStroke: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [Color.white.opacity(0.95), teal.opacity(0.10), Color.black.opacity(0.035)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.8
            )
    }

    // MARK: - Code block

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

    // MARK: - Content parser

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
        case table([String], [[String]])
        case divider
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

    private func markdownText(_ text: String) -> AttributedString {
        var result = AttributedString()
        var remaining = text[...]

        while let start = remaining.firstIndex(of: "`") {
            let prefix = String(remaining[..<start])
            result += parsedInline(prefix)

            let afterStart = remaining.index(after: start)
            guard let end = remaining[afterStart...].firstIndex(of: "`") else {
                result += parsedInline(String(remaining[start...]))
                return result
            }

            var code = AttributedString(String(remaining[afterStart..<end]))
            code.font = .system(size: 14, design: .monospaced)
            code.foregroundColor = Color(hex: "333333")
            code.backgroundColor = Color(hex: "F0EFEB")
            result += code
            remaining = remaining[remaining.index(after: end)...]
        }

        result += parsedInline(String(remaining))
        return result
    }

    private func parsedInline(_ text: String) -> AttributedString {
        var parsed = (try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)
        parsed.foregroundColor = textPrimary
        return parsed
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
                blocks.append(.divider)
            } else if line.hasPrefix("> ") {
                flushParagraph()
                blocks.append(.quote(String(line.dropFirst(2))))
            } else if isMarkdownTableStart(lines: lines, index: index) {
                flushParagraph()
                let table = parseTable(lines: lines, startIndex: index)
                blocks.append(.table(table.headers, table.rows))
                index = table.nextIndex
                continue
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
                blocks.append(.heading(String(line.dropFirst(2)), 2))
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
            Text(markdownText(text))
                .font(.system(size: headingSize(level), weight: level <= 2 ? .bold : .semibold))
                .foregroundColor(textPrimary)
                .padding(.top, level <= 2 ? 12 : 7)
                .padding(.bottom, 1)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        case .bullet(let text, let level):
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(level == 0 ? "•" : "◦")
                    .font(.system(size: level == 0 ? 16 : 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 10, alignment: .center)
                Text(markdownText(text))
                    .font(.system(size: 16, weight: .regular, design: .default))
                    .foregroundColor(textPrimary)
                    .lineSpacing(7)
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
                Text(markdownText(text))
                    .font(.system(size: 16, weight: .regular, design: .default))
                    .foregroundColor(textPrimary)
                    .lineSpacing(7)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, CGFloat(level) * 18)
            .padding(.vertical, 1)
        case .ordered(let marker, let text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(marker)
                    .font(.system(size: 16))
                    .foregroundColor(textPrimary)
                    .frame(width: 22, alignment: .trailing)
                Text(markdownText(text))
                    .font(.system(size: 16, weight: .regular, design: .default))
                    .foregroundColor(textPrimary)
                    .lineSpacing(7)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(teal.opacity(0.45))
                    .frame(width: 3)
                Text(markdownText(text))
                    .font(.system(size: 15))
                    .foregroundColor(textPrimary.opacity(0.84))
                    .lineSpacing(6)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
            .padding(.leading, 2)
        case .table(let headers, let rows):
            tableView(headers: headers, rows: rows)
        case .divider:
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1)
                .padding(.vertical, 8)
        case .paragraph(let text):
            Text(markdownText(text))
                .font(.system(size: 16, weight: .regular, design: .default))
                .foregroundColor(textPrimary)
                .lineSpacing(7)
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

    private func isMarkdownTableStart(lines: [String], index: Int) -> Bool {
        guard index + 1 < lines.count else { return false }
        return isTableLine(lines[index]) && isSeparatorLine(lines[index + 1])
    }

    private func isTableLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return trimmed.contains("|") && trimmed.split(separator: "|", omittingEmptySubsequences: false).count >= 2
    }

    private func isSeparatorLine(_ line: String) -> Bool {
        let cells = tableCells(line)
        guard !cells.isEmpty else { return false }
        return cells.allSatisfy { cell in
            let trimmed = cell.trimmingCharacters(in: .whitespaces)
            return !trimmed.isEmpty && trimmed.allSatisfy { $0 == "-" || $0 == ":" }
        }
    }

    private func parseTable(lines: [String], startIndex: Int) -> (headers: [String], rows: [[String]], nextIndex: Int) {
        let headers = tableCells(lines[startIndex])
        var rows: [[String]] = []
        var index = startIndex + 2
        while index < lines.count, isTableLine(lines[index]) {
            let row = tableCells(lines[index])
            if !row.isEmpty {
                rows.append(row)
            }
            index += 1
        }
        return (headers, rows, index)
    }

    private func tableCells(_ line: String) -> [String] {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("|") { trimmed.removeFirst() }
        if trimmed.hasSuffix("|") { trimmed.removeLast() }
        return trimmed
            .split(separator: "|", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
    }

    private func tableView(headers: [String], rows: [[String]]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                tableRow(headers, isHeader: true)
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    tableRow(row, isHeader: false)
                        .background(index.isMultiple(of: 2) ? Color.white.opacity(0.55) : Color.clear)
                }
            }
            .background(Color(hex: "F7F6F3"))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.black.opacity(0.07), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(.vertical, 4)
    }

    private func tableRow(_ cells: [String], isHeader: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                Text(markdownText(cell))
                    .font(.system(size: 13, weight: isHeader ? .semibold : .regular))
                    .foregroundColor(textPrimary)
                    .lineLimit(3)
                    .frame(width: 132, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(isHeader ? Color(hex: "EDEBE6") : Color.clear)
            }
        }
    }

    private func responseToolbar(modelId: String) -> some View {
        HStack(spacing: 16) {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10))
                    .foregroundColor(teal)
                Text(AIModel.model(by: modelId)?.name ?? modelId)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(textFaint)
                if let cost = message.responseCost {
                    Text(String(format: "$%.4f", cost))
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(teal)
                }
            }

            Spacer()

            Button {
                shareMessage()
            } label: {
                Image(systemName: "square.and.arrow.up")
            }
            .buttonStyle(.plain)

            Button {
                copyToPasteboard(message.content)
                copiedMessage = true
            } label: {
                Image(systemName: copiedMessage ? "checkmark" : "doc.on.doc")
                    .foregroundColor(copiedMessage ? teal : textFaint)
            }
            .buttonStyle(.plain)
        }
        .font(.system(size: 14))
        .foregroundColor(textFaint)
        .padding(.top, 2)
    }

    private func copyToPasteboard(_ value: String) {
        UIPasteboard.general.string = value
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            copiedMessage = false
            copiedCode = false
        }
    }

    private func shareMessage() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            copyToPasteboard(message.content)
            return
        }

        let controller = UIActivityViewController(activityItems: [message.content], applicationActivities: nil)
        root.present(controller, animated: true)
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

    private func attachmentPill(_ attachments: [Message.Attachment]) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) {
                showAttachmentList.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "paperclip")
                    .font(.system(size: 13))
                Text("\(attachments.count) bilagor")
                    .font(.system(size: 14))
                Image(systemName: showAttachmentList ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundColor(Color(hex: "333333"))
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Color(hex: "EFEFED"))
            .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 0.5))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func attachmentDropdown(_ attachments: [Message.Attachment]) -> some View {
        VStack(spacing: 0) {
            ForEach(attachments) { att in
                HStack(spacing: 10) {
                    Image(systemName: att.fileType.iconName)
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: "555555"))
                        .frame(width: 20)
                    Text(att.fileName)
                        .font(.system(size: 14))
                        .foregroundColor(textPrimary)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .frame(height: 40)
                if att.id != attachments.last?.id {
                    Divider().background(Color.black.opacity(0.06))
                }
            }
        }
        .frame(maxWidth: 280)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 8)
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
