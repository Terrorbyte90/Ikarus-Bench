import Foundation

struct LocalGeneratedResponse {
    let content: String
    let thinkingSteps: [Message.ThinkingStep]
}

enum LocalResponseSanitizer {
    static func parse(_ text: String) -> LocalGeneratedResponse {
        let thinkingText = extractThinking(from: text)
        let content = clean(text)
        return LocalGeneratedResponse(
            content: content,
            thinkingSteps: thinkingSteps(from: thinkingText)
        )
    }

    static func clean(_ text: String) -> String {
        var output = text

        while let start = output.range(of: "<think>", options: .caseInsensitive),
              let end = output.range(of: "</think>", options: .caseInsensitive, range: start.upperBound..<output.endIndex) {
            output.removeSubrange(start.lowerBound..<end.upperBound)
        }

        if let danglingThink = output.range(of: "<think>", options: .caseInsensitive) {
            output.removeSubrange(danglingThink.lowerBound..<output.endIndex)
        }

        let stopMarkers = [
            "<|im_end|>",
            "<|endoftext|>",
            "<|im_start|>",
            "User:",
            "\nUser:",
            "user:",
            "\nuser:",
            "Human:",
            "\nHuman:",
            "human:",
            "\nhuman:",
            "Assistant:",
            "\nAssistant:",
            "assistant:",
            "\nassistant:"
        ]

        for marker in stopMarkers {
            if let range = output.range(of: marker) {
                output.removeSubrange(range.lowerBound..<output.endIndex)
            }
        }

        return output
            .replacingOccurrences(of: "<think>", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "</think>", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func thinkingSteps(from text: String) -> [Message.ThinkingStep] {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.isEmpty else { return [] }

        let lines = normalized
            .components(separatedBy: .newlines)
            .map { line in
                line.trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "-*•0123456789. "))
            }
            .filter { !$0.isEmpty }

        let rawSteps: [String]
        if lines.count > 1 {
            rawSteps = lines
        } else {
            rawSteps = normalized
                .components(separatedBy: CharacterSet(charactersIn: ".!?"))
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }

        return rawSteps.prefix(8).map { step in
            Message.ThinkingStep(title: String(step.prefix(180)), isComplete: true)
        }
    }

    private static func extractThinking(from text: String) -> String {
        var searchRange = text.startIndex..<text.endIndex
        var chunks: [String] = []

        while let start = text.range(of: "<think>", options: .caseInsensitive, range: searchRange) {
            if let end = text.range(of: "</think>", options: .caseInsensitive, range: start.upperBound..<text.endIndex) {
                chunks.append(String(text[start.upperBound..<end.lowerBound]))
                searchRange = end.upperBound..<text.endIndex
            } else {
                chunks.append(String(text[start.upperBound..<text.endIndex]))
                break
            }
        }

        return chunks.joined(separator: "\n")
    }
}
