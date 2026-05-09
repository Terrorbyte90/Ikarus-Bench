import Foundation

@MainActor
class LocalModelService: ObservableObject {
    static let shared = LocalModelService()
    
    @Published var isModelLoaded: Bool = false
    @Published var isLoading: Bool = false
    @Published var loadedModelId: String?
    @Published var lastError: String?
    
    private init() {}
    
    func loadModel(_ modelId: String = "qwen1.7b") async {
        let canonicalModelId = canonicalLocalModelId(modelId)
        guard !isLoading else { return }
        if isModelLoaded, canonicalLocalModelId(loadedModelId ?? "") == canonicalModelId { return }
        isLoading = true
        lastError = nil

        if canonicalModelId == "apple-on-device" {
            // Verify that the Apple Foundation Model is actually available before
            // marking the service as loaded.  A bare sleep + flag-set is a race:
            // the model may not be ready, and callers would silently receive errors.
            do {
                try await AppleOnDeviceModelService.generateResponse(prompt: "ping")
                loadedModelId = canonicalModelId
                isModelLoaded = true
            } catch {
                isModelLoaded = false
                lastError = error.localizedDescription
                print("[LocalModelService] apple-on-device unavailable: \(error.localizedDescription)")
            }
            isLoading = false
            return
        }

        let session = LocalModelSessionStore.shared.session(for: canonicalModelId)
        await session.loadModel()
        loadedModelId = canonicalModelId
        if case .loaded = session.status {
            isModelLoaded = true
        } else if case .error(let message) = session.status {
            isModelLoaded = false
            lastError = message
        } else {
            isModelLoaded = false
        }
        isLoading = false
    }
    
    func generateResponse(prompt: String, modelId: String = "qwen1.7b", maxTokens: Int = 512) async -> String {
        let result = await generateResponseWithThinking(prompt: prompt, modelId: modelId, maxTokens: maxTokens)
        return result.content
    }

    func generateResponseWithThinking(prompt: String, modelId: String = "qwen1.7b", maxTokens: Int = 512) async -> LocalGeneratedResponse {
        let canonicalModelId = canonicalLocalModelId(modelId)
        await loadModel(canonicalModelId)

        switch canonicalModelId {
        case "apple-on-device":
            return await appleOnDeviceResponse(prompt: prompt)
        default:
            return await qwenResponse(prompt: prompt, modelId: canonicalModelId, maxTokens: maxTokens)
        }
    }

    func streamResponseWithThinking(
        prompt: String,
        modelId: String = "qwen1.7b",
        maxTokens: Int = 512,
        onUpdate: @escaping @MainActor (LocalGeneratedResponse) -> Void
    ) async -> LocalGeneratedResponse {
        let canonicalModelId = canonicalLocalModelId(modelId)
        await loadModel(canonicalModelId)

        switch canonicalModelId {
        case "apple-on-device":
            let response = await appleOnDeviceResponse(prompt: prompt)
            onUpdate(response)
            return response
        default:
            return await qwenStreamingResponse(
                prompt: prompt,
                modelId: canonicalModelId,
                maxTokens: maxTokens,
                onUpdate: onUpdate
            )
        }
    }

    private func qwenResponse(prompt: String, modelId: String, maxTokens: Int) async -> LocalGeneratedResponse {
        let session = LocalModelSessionStore.shared.session(for: modelId)
        if case .loaded = session.status {
            do {
                let formattedPrompt = qwenFormattedPrompt(prompt)
                let effectiveMaxTokens = effectiveMaxTokens(for: prompt, requested: maxTokens)

                let response = try await session.generate(
                    prompt: formattedPrompt,
                    config: qwenSamplingConfig(modelId: modelId, maxTokens: effectiveMaxTokens),
                    onToken: { _ in }
                )
                let parsed = LocalResponseSanitizer.parse(response)
                if !parsed.content.isEmpty {
                    return parsed
                }
            } catch {
                lastError = error.localizedDescription
                print("[LocalModelService] Qwen generation failed: \(error.localizedDescription)")
            }
        } else {
            // Session not loaded — provide a more specific diagnostic
            let statusDesc: String? = {
                switch session.status {
                case .unloaded:
                    return "Modellen är inte laddad. Försök ladda om."
                case .loading(let progress):
                    return "Modellen laddas fortfarande (\(Int(progress * 100))%). Vänta och försök igen."
                case .error(let msg):
                    return "Modellfel: \(msg)"
                case .loaded:
                    return nil
                }
            }()
            if let desc = statusDesc {
                lastError = desc
            }
        }

        let errorMsg = lastError ?? "Okänt lokalt modellfel"
        return LocalGeneratedResponse(content: """
        Jag försökte köra **Qwen1.7B** lokalt, men lokal inferens kunde inte starta.

        `\(errorMsg)`
        """, thinkingSteps: [])
    }

    private func qwenStreamingResponse(
        prompt: String,
        modelId: String,
        maxTokens: Int,
        onUpdate: @escaping @MainActor (LocalGeneratedResponse) -> Void
    ) async -> LocalGeneratedResponse {
        let session = LocalModelSessionStore.shared.session(for: modelId)
        guard case .loaded = session.status else {
            return await qwenResponse(prompt: prompt, modelId: modelId, maxTokens: maxTokens)
        }

        do {
            let formattedPrompt = qwenFormattedPrompt(prompt)
            let effectiveMaxTokens = effectiveMaxTokens(for: prompt, requested: maxTokens)

            // Use an actor instead of NSLock to avoid blocking the calling thread
            // while the token callback races with the generate loop.
            actor TokenAccumulator {
                var rawOutput = ""
                var lastEmit = Date.distantPast

                func append(_ token: String) -> (snapshot: String, shouldEmit: Bool) {
                    rawOutput += token
                    let now = Date()
                    let shouldEmit = now.timeIntervalSince(lastEmit) > 0.08 || token.contains("\n")
                    if shouldEmit { lastEmit = now }
                    return (rawOutput, shouldEmit)
                }
            }
            let accumulator = TokenAccumulator()

            let response = try await session.generate(
                prompt: formattedPrompt,
                config: qwenSamplingConfig(modelId: modelId, maxTokens: effectiveMaxTokens),
                onToken: { token in
                    Task {
                        let (snapshot, shouldEmit) = await accumulator.append(token)
                        guard shouldEmit else { return }
                        let parsed = LocalResponseSanitizer.parse(snapshot)
                        await MainActor.run { onUpdate(parsed) }
                    }
                }
            )

            let parsed = LocalResponseSanitizer.parse(response)
            onUpdate(parsed)
            return parsed.content.isEmpty ? await qwenResponse(prompt: prompt, modelId: modelId, maxTokens: maxTokens) : parsed
        } catch {
            lastError = error.localizedDescription
            return LocalGeneratedResponse(content: """
            Jag försökte köra **Qwen1.7B** lokalt, men lokal inferens kunde inte starta.

            `\(error.localizedDescription)`
            """, thinkingSteps: [])
        }
    }

    private func qwenFormattedPrompt(_ prompt: String) -> String {
        """
        <|im_start|>system
        Du är Ikarus, en snabb, hjälpsam lokal AI-assistent.
        Svara alltid på svenska om användaren inte uttryckligen ber om ett annat språk.
        Du får tänka kort innan svaret. Lägg då endast korta statussteg mellan <think> och </think>, inte privat kedjeresonemang.
        Efter </think> skriver du bara det synliga svaret till användaren.
        Skriv markdown när det gör svaret tydligare: rubriker, listor, tabeller och kodblock.
        Skriv aldrig rollnamn som User, Human eller Assistant, och hitta inte på nya användarfrågor.
        <|im_end|>
        <|im_start|>user
        \(prompt)
        <|im_end|>
        <|im_start|>assistant
        """
    }

    private func effectiveMaxTokens(for prompt: String, requested: Int) -> Int {
        prompt.count < 120 ? min(requested, 220) : requested
    }

    private func qwenSamplingConfig(modelId: String, maxTokens: Int) -> SamplingConfig {
        SamplingConfig(
            temperature: 0.12,
            topP: 0.82,
            maxTokens: maxTokens,
            contextSize: UInt32(LocalModelSession.contextSize(for: modelId))
        )
    }

    private func canonicalLocalModelId(_ modelId: String) -> String {
        modelId == "qwen3-1.7b-local" ? "qwen1.7b" : modelId
    }

    private func appleOnDeviceResponse(prompt: String) async -> LocalGeneratedResponse {
        do {
            let content = try await AppleOnDeviceModelService.generateResponse(prompt: prompt)
            return LocalGeneratedResponse(content: content, thinkingSteps: [])
        } catch {
            lastError = error.localizedDescription
            return LocalGeneratedResponse(content: """
            Apple On-Device kunde inte starta på den här miljön.

            `\(error.localizedDescription)`
            """, thinkingSteps: [])
        }
    }
    
    func indexRepo(files: [String]) async -> RepoSnapshot {
        // Qwen1.7B indexes the repo
        var snapshot = RepoSnapshot(
            root: "",
            branches: [],
            files: [],
            stackSummary: "",
            lastCommits: [],
            dirty: false
        )
        
        for file in files {
            let ext = (file as NSString).pathExtension
            let language = languageForExtension(ext)
            let fileSize: Int
            if let attrs = try? FileManager.default.attributesOfItem(atPath: file),
               let sizeValue = attrs[.size] as? NSNumber {
                fileSize = sizeValue.intValue
            } else {
                fileSize = 0
            }
            snapshot.files.append(RepoSnapshot.RepoFileMeta(
                path: file,
                size: fileSize,
                language: language
            ))
        }
        
        return snapshot
    }
    
    private func languageForExtension(_ ext: String) -> String? {
        let map: [String: String] = [
            "swift": "Swift",
            "kt": "Kotlin",
            "java": "Java",
            "js": "JavaScript",
            "ts": "TypeScript",
            "py": "Python",
            "rb": "Ruby",
            "go": "Go",
            "rs": "Rust",
            "md": "Markdown",
            "json": "JSON",
            "yaml": "YAML",
            "xml": "XML",
            "html": "HTML",
            "css": "CSS",
            "sql": "SQL"
        ]
        return map[ext.lowercased()]
    }
}
