import Foundation

enum LocalModelFileResolver {
    private static let minimumModelBytes = 120 * 1024 * 1024 // 120 MB sanity floor

    static func resolveModelURL(for modelId: String, logPrefix: String) throws -> URL {
        let candidateNames = candidateFileNames(for: modelId)
        let supportDir = try supportModelsDirectory()

        for candidate in candidateNames {
            let localURL = supportDir.appendingPathComponent(candidate)
            if let validated = try validatedModelIfUsable(at: localURL, logPrefix: logPrefix) {
                return validated
            }
        }

        let bundleCandidates = bundleCandidateURLs(for: candidateNames)
        for sourceURL in bundleCandidates {
            if let validated = try validatedModelIfUsable(at: sourceURL, logPrefix: logPrefix) {
                print("\(logPrefix) Using bundled model directly: \(sourceURL.lastPathComponent)")
                return validated
            }
        }

        throw LlamaError.modelNotFound(
            "Model '\(modelId)' (kandidatfil: \(candidateNames.first ?? "okänd")) saknas i app-bundle eller är korrupt."
        )
    }

    // MARK: - Helpers

    private static func candidateFileNames(for modelId: String) -> [String] {
        switch modelId {
        case "qwen1.7b", "qwen3-1.7b-local":
            return ["Qwen3-1.7B-Q4_K_M.gguf"]
        default:
            // Construct a best-guess filename from the modelId so the resolver
            // can still locate conventionally-named .gguf files for unknown
            // model IDs rather than failing silently with an empty candidate list.
            let sanitized = modelId
                .replacingOccurrences(of: " ", with: "-")
                .replacingOccurrences(of: "/", with: "-")
            return ["\(sanitized).gguf", "\(sanitized)-Q4_K_M.gguf"]
        }
    }

    private static func supportModelsDirectory() throws -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Ikarus", isDirectory: true)
            .appendingPathComponent("Models", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func validatedModelIfUsable(at url: URL, logPrefix: String) throws -> URL? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        if size < Int64(minimumModelBytes) {
            print("\(logPrefix) Ignorerar korrupt/avbruten modellkopia: \(url.lastPathComponent) (\(size) bytes)")
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        print("\(logPrefix) Found model in Application Support: \(url.lastPathComponent)")
        return url
    }

    private static func bundleCandidateURLs(for candidates: [String]) -> [URL] {
        var urls: [URL] = []
        let roots: [URL] = [
            Bundle.main.resourceURL,
            Bundle.main.bundleURL,
        ].compactMap { $0 }

        for root in roots {
            for fileName in candidates {
                urls.append(root.appendingPathComponent(fileName))
                urls.append(root.appendingPathComponent("Models").appendingPathComponent(fileName))
                urls.append(root.appendingPathComponent("Resources").appendingPathComponent("Models").appendingPathComponent(fileName))
            }
        }
        return urls
    }
}
