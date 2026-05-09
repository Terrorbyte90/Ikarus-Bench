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
        // --- Step 1: strip paired and dangling <think>…</think> blocks ---
        var output = text
        while let start = output.range(of: "<think>", options: .caseInsensitive),
              let end = output.range(of: "</think>", options: .caseInsensitive, range: start.upperBound..<output.endIndex) {
            output.removeSubrange(start.lowerBound..<end.upperBound)
        }
        if let danglingThink = output.range(of: "<think>", options: .caseInsensitive) {
            output.removeSubrange(danglingThink.lowerBound..<output.endIndex)
        }

        // --- Step 2: single-pass stop-marker search ---
        // Hard stop-markers: any occurrence terminates the response.
        let hardMarkers = ["<|im_end|>", "<|endoftext|>", "<|im_start|>"]

        // Soft (role) stop-markers: only clip when the marker appears at the
        // beginning of a new line and looks like a genuine role prefix, i.e.
        //   \n<Role>: <non-empty text>
        // This avoids cutting off valid content that merely *mentions* "User:"
        // mid-sentence (e.g. "The User: A or User: B pattern is common in…").
        //
        // Pattern: newline, optional spaces, role word (case-insensitive),
        //          colon, at least one space or printable char.
        let rolePattern = try? NSRegularExpression(
            pattern: #"\n[ \t]*(User|Human|Assistant|user|human|assistant)[ \t]*:[ \t]*\S"#
        )

        var cutIndex = output.endIndex

        // Check hard markers first.
        for marker in hardMarkers {
            if let r = output.range(of: marker, options: .caseInsensitive) {
                if r.lowerBound < cutIndex { cutIndex = r.lowerBound }
            }
        }

        // Check soft role markers.
        if let regex = rolePattern {
            let nsRange = NSRange(output.startIndex..., in: output)
            if let match = regex.firstMatch(in: output, range: nsRange),
               let swiftRange = Range(match.range, in: output) {
                // Clip at the newline that precedes the role prefix.
                if swiftRange.lowerBound < cutIndex { cutIndex = swiftRange.lowerBound }
            }
        }

        if cutIndex < output.endIndex {
            output = String(output[..<cutIndex])
        }

        // Remove any residual bare tags (from partially-stripped think blocks).
        output = output
            .replacingOccurrences(of: "<think>", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "</think>", with: "", options: .caseInsensitive)

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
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
