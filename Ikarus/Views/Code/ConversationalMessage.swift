import SwiftUI

// MARK: - ConversationalMessage
/// Renders messages in a natural conversational style (like Claude Code)
/// No bubbles, just text flow with status indicators for what the AI is doing/has done.
struct ConversationalMessage: View {
    let message: Message
    @State private var copiedMessage = false
    @State private var copiedCodes: Set<Int> = []
    @State private var parsedParts: [ContentPart] = []
    @State private var parsedContent_lastInput: String = ""
    @State private var copiedMessageTimer: Task<Void, Never>? = nil
    @State private var copiedCodeTimers: [Int: Task<Void, Never>] = [:]

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let bg = Color(hex: "F9F9F9")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if message.role == .system {
                systemMessageView
            } else if message.role == .user {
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
                    .frame(maxWidth: 600, alignment: .trailing)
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

                    // Model info footer (visas efter streaming är klar)
                    if !message.isStreaming && !message.content.isEmpty {
                        modelInfoFooter
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }

    // MARK: - System Message
    @ViewBuilder
    private var systemMessageView: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 1)
                .fill(Color(hex: "BCBCBE"))
                .frame(width: 2)
                .padding(.vertical, 1)
            Text(message.content)
                .font(.system(size: 12, weight: .regular, design: .monospaced))
                .foregroundColor(Color(hex: "8E8E93"))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
    }

    // MARK: - Model Info Footer
    @ViewBuilder
    private var modelInfoFooter: some View {
        HStack(spacing: 6) {
            if let modelId = message.modelUsed {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(teal)
                Text(AIModel.model(by: modelId)?.name ?? shortModelId(modelId))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(textMuted)
                    .lineLimit(1)
            }

            if let cost = message.responseCost, cost > 0 {
                Text("·")
                    .font(.system(size: 11))
                    .foregroundColor(textFaint)
                Text("$\(String(format: "%.4f", cost))")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(teal.opacity(0.8))
            }

            Spacer()

            Button {
                copyToPasteboard(message.content)
                copiedMessage = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: copiedMessage ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12, weight: copiedMessage ? .semibold : .regular))
                    if copiedMessage {
                        Text("Kopierat")
                            .font(.system(size: 11, weight: .medium))
                    }
                }
                .foregroundColor(copiedMessage ? teal : textFaint)
            }
            .buttonStyle(.plain)
            .animation(.easeInOut(duration: 0.2), value: copiedMessage)
        }
        .padding(.top, 6)
    }

    private func shortModelId(_ id: String) -> String {
        // Visa bara den sista delen av model-ID: "openai/gpt-4o" → "gpt-4o"
        id.components(separatedBy: "/").last ?? id
    }

    // MARK: - Status Indicator
    /// Shows animated status while the AI is working
    @ViewBuilder
    private func assistantStatusIndicator() -> some View {
        if let steps = message.thinkingSteps, !steps.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(steps) { step in
                    HStack(spacing: 8) {
                        if step.isComplete {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(teal)
                        } else if step.isAnimating {
                            TimelineView(.animation(minimumInterval: 0.4, paused: false)) { _ in
                                Circle()
                                    .fill(teal)
                                    .frame(width: 6, height: 6)
                            }
                        } else {
                            Circle()
                                .stroke(textFaint, lineWidth: 1.5)
                                .frame(width: 6, height: 6)
                        }
                        Text(step.title)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(textMuted)
                            .lineLimit(1)
                    }
                }
            }
        } else {
            HStack(spacing: 8) {
                ProgressDots()
                Text("Arbetar...")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(textMuted)
            }
        }
    }

    // MARK: - Content View
    /// Renders the parsed markdown content conversationally
    @ViewBuilder
    private func contentView(for content: String) -> some View {
        // Always use the cached parsedParts (kept in sync by onChange + onAppear).
        // During streaming, the cache may briefly lag one render cycle — that's fine and
        // avoids calling the expensive parseContent() on every SwiftUI body re-evaluation.
        let parts = parsedParts
        VStack(alignment: .leading, spacing: 8) {
            // Track code block index for copied state
            let indexed: [(Int, ContentPart)] = {
                var codeIdx = 0
                return parts.map { part -> (Int, ContentPart) in
                    if case .code = part {
                        let idx = codeIdx
                        codeIdx += 1
                        return (idx, part)
                    }
                    return (-1, part)
                }
            }()
            ForEach(Array(indexed.enumerated()), id: \.offset) { _, pair in
                let (codeIdx, part) = pair
                switch part {
                case .text(let t):
                    ForEach(Array(parseMarkdownBlocks(t).enumerated()), id: \.offset) { _, block in
                        markdownBlock(block)
                    }
                case .code(let code, let lang):
                    codeBlock(code, language: lang, index: codeIdx)
                }
            }
        }
        .onChange(of: content) { _, newContent in
            parsedContent_lastInput = newContent
            parsedParts = parseContent(newContent)
        }
        .onAppear {
            if parsedContent_lastInput != content {
                parsedContent_lastInput = content
                parsedParts = parseContent(content)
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
                Text(inlineAttributed(text))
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
                Text(inlineAttributed(text))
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
                Text(inlineAttributed(text))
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
                Text(inlineAttributed(text))
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(textPrimary.opacity(0.8))
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
            .padding(.leading, 2)
        case .paragraph(let text):
            Text(inlineAttributed(text))
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(textPrimary)
                .lineSpacing(5)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func inlineAttributed(_ raw: String) -> AttributedString {
        guard let regex = try? NSRegularExpression(pattern: "\\*\\*(.+?)\\*\\*|\\*(.+?)\\*|`([^`]+)`") else {
            return AttributedString(raw)
        }
        let matches = regex.matches(in: raw, range: NSRange(raw.startIndex..., in: raw))
        guard !matches.isEmpty else { return AttributedString(raw) }
        var result = AttributedString()
        var cursor = raw.startIndex
        for match in matches {
            guard let matchRange = Range(match.range, in: raw) else { continue }
            if cursor < matchRange.lowerBound {
                result.append(AttributedString(String(raw[cursor..<matchRange.lowerBound])))
            }
            if match.range(at: 1).location != NSNotFound, let r = Range(match.range(at: 1), in: raw) {
                var part = AttributedString(String(raw[r]))
                part.font = Font.system(size: 16, weight: .bold)
                result.append(part)
            } else if match.range(at: 2).location != NSNotFound, let r = Range(match.range(at: 2), in: raw) {
                var part = AttributedString(String(raw[r]))
                part.font = Font.system(size: 16, weight: .regular).italic()
                result.append(part)
            } else if match.range(at: 3).location != NSNotFound, let r = Range(match.range(at: 3), in: raw) {
                var part = AttributedString(String(raw[r]))
                part.font = Font.system(size: 14, design: .monospaced)
                part.foregroundColor = teal
                result.append(part)
            }
            cursor = matchRange.upperBound
        }
        if cursor < raw.endIndex {
            result.append(AttributedString(String(raw[cursor...])))
        }
        return result
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level {
        case 1: return 20
        case 2: return 18
        default: return 16
        }
    }

    // MARK: - Code Block
    private func codeBlock(_ code: String, language: String?, index: Int) -> some View {
        let isCopied = copiedCodes.contains(index)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(teal)
                    Text(language ?? "code")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(textMuted)
                }
                Spacer()
                Button {
                    copyToPasteboard(code)
                    copiedCodes.insert(index)
                    copiedCodeTimers[index]?.cancel()
                    copiedCodeTimers[index] = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                        if !Task.isCancelled {
                            copiedCodes.remove(index)
                            copiedCodeTimers.removeValue(forKey: index)
                        }
                    }
                } label: {
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 13, weight: isCopied ? .semibold : .regular))
                        .foregroundColor(isCopied ? teal : textMuted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(hex: "F5F5F5"))

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(size: 13, weight: .regular, design: .monospaced))
                    .foregroundColor(textPrimary)
                    .textSelection(.enabled)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Color(hex: "FAFAF9"))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: - Helpers
    private func copyToPasteboard(_ value: String) {
        UIPasteboard.general.string = value
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - ProgressDots
/// Tre animerade prickar som indikerar att AI arbetar.
private struct ProgressDots: View {
    @State private var phase: Int = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color(hex: "BCBCBE"))
                    .frame(width: 5, height: 5)
                    .scaleEffect(phase == i ? 1.4 : 1.0)
                    .animation(.easeInOut(duration: 0.4), value: phase)
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 400_000_000)
                phase = (phase + 1) % 3
            }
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
