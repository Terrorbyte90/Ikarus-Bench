import SwiftUI

/// MessageBubble - Premium conversational message display for Chat
/// Replaces old bubble-based design with natural text flow like Claude Code
struct MessageBubble: View {
    let message: Message
    @State private var showAttachmentList = false
    @State private var copiedMessage = false
    @State private var copiedMessageTimer: Task<Void, Never>? = nil
    @State private var copiedCodeIndex: Int? = nil
    @State private var copiedCodeTimer: Task<Void, Never>? = nil
    @State private var parsedParts: [ContentPart] = []
    @State private var parsedContent_lastInput: String = ""

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if message.role == .user {
                // User message: right-aligned, subtle styling
                HStack(spacing: 12) {
                    Spacer(minLength: 60)
                    VStack(alignment: .trailing, spacing: 4) {
                        if !message.content.isEmpty {
                            Text(message.content)
                                .font(.system(size: 16, weight: .regular))
                                .foregroundColor(textPrimary)
                                .lineSpacing(5)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if let attachments = message.attachments, !attachments.isEmpty {
                            attachmentPill(attachments)
                            if showAttachmentList {
                                attachmentDropdown(attachments)
                            }
                        }
                    }
                    .frame(maxWidth: 320, alignment: .trailing)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            } else {
                // Assistant message: conversational, left-aligned
                VStack(alignment: .leading, spacing: 10) {
                    // Sequential thoughts — only while waiting for response
                    if message.isStreaming && message.content.isEmpty {
                        if let steps = message.thinkingSteps, !steps.isEmpty {
                            thoughtTextView(steps)
                        }
                    }

                    // Main content
                    if !message.content.isEmpty {
                        contentView(for: message.content)
                    }

                    // Sources (if available)
                    if let sources = message.sources, !sources.isEmpty {
                        sourcesView(sources)
                    }

                    // Model info and actions (after streaming completes)
                    if !message.isStreaming && !message.content.isEmpty {
                        if let modelId = message.modelUsed {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(teal)
                                Text(AIModel.model(by: modelId)?.name ?? modelId)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(textMuted)
                                if let firstMs = message.firstTokenLatencyMs {
                                    Text("· \(String(format: "%.1fs", Double(firstMs) / 1000.0))")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(teal.opacity(0.85))
                                        .accessibilityIdentifier("chat_first_token_latency")
                                }
                                if let cost = message.responseCost {
                                    Text("$\(String(format: "%.4f", cost))")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(teal)
                                }
                                Spacer()

                                Button {
                                    shareMessage()
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(textFaint)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    copyMessage()
                                } label: {
                                    Image(systemName: copiedMessage ? "checkmark" : "doc.on.doc")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(copiedMessage ? teal : textFaint)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.top, 6)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }

    // MARK: - Thought Indicator View
    /// Premium single-step indicator with arc spinner and animated dots.
    @ViewBuilder
    private func thoughtTextView(_ steps: [Message.ThinkingStep]) -> some View {
        let active = steps.first(where: { $0.isAnimating }) ?? steps.last
        Group {
            if let step = active {
                Text(step.title.isEmpty ? "Tänker..." : step.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(textMuted)
                    .accessibilityIdentifier("chat_thinking_text")
                    .id(step.title)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: active?.title)
    }

    // MARK: - Content View
    /// Renders content with full markdown support. Uses cached parsed parts.
    @ViewBuilder
    private func contentView(for content: String) -> some View {
        let parts = content == parsedContent_lastInput ? parsedParts : parseContent(content)
        // Compute a running code-block index so each block gets a unique ID
        VStack(alignment: .leading, spacing: 8) {
            contentParts(parts)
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

    @ViewBuilder
    private func contentParts(_ parts: [ContentPart]) -> some View {
        // Track code block index via enumeration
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

    // MARK: - Markdown Parsing & Rendering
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
                .padding(.top, level <= 2 ? 10 : 6)
                .padding(.bottom, 4)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

        case .bullet(let text, let level):
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(level == 0 ? "•" : "◦")
                    .font(.system(size: level == 0 ? 16 : 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 12, alignment: .center)
                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(textPrimary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, CGFloat(level) * 16)
            .padding(.vertical, 2)

        case .task(let text, let checked, let level):
            HStack(alignment: .firstTextBaseline, spacing: 10) {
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
            .padding(.leading, CGFloat(level) * 16)
            .padding(.vertical, 2)

        case .ordered(let marker, let text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(marker)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(textPrimary)
                    .frame(width: 28, alignment: .trailing)
                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(textPrimary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)

        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(teal.opacity(0.4))
                    .frame(width: 3)
                Text(text)
                    .font(.system(size: 15, weight: .regular, design: .default))
                    .foregroundColor(textPrimary.opacity(0.8))
                    .lineSpacing(5)
                    .italic()
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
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
        case 1: return 22
        case 2: return 19
        default: return 16
        }
    }

    // MARK: - Code Block (Premium styling)
    private func codeBlock(_ code: String, language: String?, index: Int) -> some View {
        let isCopied = copiedCodeIndex == index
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
                    copiedCodeIndex = index
                    copiedCodeTimer?.cancel()
                    copiedCodeTimer = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                        if !Task.isCancelled && copiedCodeIndex == index { copiedCodeIndex = nil }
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

    // MARK: - Sources
    private func sourcesView(_ sources: [Message.Source]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(teal)
                Text("Källor")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(textMuted)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(sources) { source in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(source.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(textPrimary)
                                .lineLimit(1)
                            if let snippet = source.snippet {
                                Text(snippet)
                                    .font(.system(size: 10))
                                    .foregroundColor(textMuted)
                                    .lineLimit(2)
                            }
                        }
                        .frame(width: 140, alignment: .leading)
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(8)
                        .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
                    }
                }
            }
        }
        .padding(.vertical, 8)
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
                    .font(.system(size: 12, weight: .semibold))
                Text("\(attachments.count) fil\(attachments.count == 1 ? "" : "er")")
                    .font(.system(size: 13, weight: .semibold))
                Image(systemName: showAttachmentList ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundColor(teal)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(teal.opacity(0.1))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    private func attachmentDropdown(_ attachments: [Message.Attachment]) -> some View {
        VStack(spacing: 0) {
            ForEach(attachments) { att in
                HStack(spacing: 10) {
                    Image(systemName: att.fileType.iconName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(teal)
                        .frame(width: 20)
                    Text(att.fileName)
                        .font(.system(size: 13, weight: .regular))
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
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.1), radius: 12, x: 0, y: 4)
    }

    // MARK: - Helpers
    private func copyToPasteboard(_ value: String) {
        UIPasteboard.general.string = value
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func copyMessage() {
        copyToPasteboard(message.content)
        copiedMessage = true
        copiedMessageTimer?.cancel()
        copiedMessageTimer = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if !Task.isCancelled {
                copiedMessage = false
            }
        }
    }

    private func shareMessage() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            copyToPasteboard(message.content)
            return
        }

        let controller = UIActivityViewController(activityItems: [message.content], applicationActivities: nil)

        // iPad requires a source view/rect to anchor the popover, otherwise it crashes.
        if let popover = controller.popoverPresentationController {
            popover.sourceView = root.view
            popover.sourceRect = CGRect(
                x: root.view.bounds.midX,
                y: root.view.bounds.midY,
                width: 1,
                height: 1
            )
            popover.permittedArrowDirections = []
        }

        root.present(controller, animated: true)
    }
}

// MARK: - Thinking Indicator

private struct ThinkingIndicatorRow: View {
    let label: String
    let teal: Color
    let textPrimary: Color

    @State private var spin: Bool = false
    @State private var dotCount: Int = 0
    @State private var dotTask: Task<Void, Never>? = nil

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(teal, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: 14, height: 14)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .animation(.linear(duration: 0.9).repeatForever(autoreverses: false), value: spin)

            Text(label + dots)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(textPrimary.opacity(0.62))
        }
        .onAppear {
            spin = true
            startDots()
        }
        .onDisappear {
            dotTask?.cancel()
        }
    }

    private var dots: String { String(repeating: ".", count: dotCount + 1) }

    private func startDots() {
        dotTask?.cancel()
        dotTask = Task { @MainActor in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 450_000_000)
                    dotCount = (dotCount + 1) % 3
                } catch { return }
            }
        }
    }
}

// MARK: - File Type Extension
extension Message.Attachment.FileType {
    var iconName: String {
        switch self {
        case .image: return "photo.fill"
        case .document: return "doc.fill"
        case .code: return "chevron.left.forwardslash.chevron.right"
        case .other: return "paperclip"
        }
    }
}

// MARK: - Preview
#Preview {
    ScrollView {
        VStack(spacing: 16) {
            MessageBubble(message: Message(role: .user, content: "Vad är SwiftUI och hur bygger man moderna iOS-appar med det?"))

            MessageBubble(message: Message(
                role: .assistant,
                content: "SwiftUI är Apples moderna ramverk för att bygga användargränssnitt på alla Apple-plattformar. Det introducerades 2019 och har blivit standarden för nya iOS-appar.\n\n## Huvudfördelar\n\n- **Deklarativ syntax** - Du beskriver hur UI:t ska se ut, inte hur det ska byggas\n- **Automatisk uppdatering** - SwiftUI uppdaterar automatiskt vyn när data ändras\n- **Crossplattform** - Samma kod för iPhone, iPad, Mac, Watch, TV\n- **Förhandsvisning** - Se ändringar i realtid i Xcode\n\n## Grundläggande struktur\n\n```swift\nstruct ContentView: View {\n    @State private var count = 0\n    \n    var body: some View {\n        VStack(spacing: 20) {\n            Text(\"Räknare: \\(count)\")\n                .font(.title)\n            \n            Button(\"Öka\") {\n                count += 1\n            }\n        }\n        .padding()\n    }\n}\n```\n\n## Bästa praktiker\n\n1. Håll vyer små och fokuserade\n2. Använd @State för lokal data\n3. Använd @ObservedObject för delad data\n4. Undvik att beräkna i body\n5. Använd `.id()` för att tvinga uppdatering när nödvändigt\n\nSwiftUI gör det möjligt att bygga professionella appar snabbare än tidigare!",
                thinkingSteps: [
                    Message.ThinkingStep(title: "Analyserar frågan", isComplete: true),
                    Message.ThinkingStep(title: "Samlar information", isComplete: true),
                    Message.ThinkingStep(title: "Strukturerar svar", isComplete: true)
                ],
                modelUsed: "gpt-4-turbo"
            ))
        }
        .padding(16)
    }
    .background(Color(hex: "F9F9F9"))
}
