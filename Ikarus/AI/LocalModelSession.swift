import Foundation
import SwiftUI

@MainActor
final class LocalModelSession: ObservableObject {
    let modelId: String

    var status: ModelStatus = .unloaded
    var currentModelURL: URL?
    var currentModelId: String

    private var bridge: LlamaCppBridge?
    private var unloadTimer: Timer?
    private let unloadDelay: TimeInterval = 600
    private let appleModelId = "apple-on-device"

    init(modelId: String) {
        self.modelId = modelId
        self.currentModelId = modelId
        ModelLoadCoordinator.shared.register(owner: .localSession, modelId: modelId) { [weak self] in
            // Avoid deadlock: Use async dispatch to main thread instead of sync
            // This prevents blocking when called from background model loading thread
            if Foundation.Thread.isMainThread {
                self?.unloadModel()
            } else {
                Task { @MainActor in
                    self?.unloadModel()
                }
            }
        }
    }

    deinit {
        ModelLoadCoordinator.shared.unregister(owner: .localSession, modelId: modelId)
    }

    func loadModel() async {
        if modelId == appleModelId {
            loadAppleFoundationModel()
            return
        }

        LocalModelSessionStore.shared.prepareForLoading(modelId: modelId)

        if currentModelId != modelId {
            unloadModel()
        }
        currentModelId = modelId
        switch status {
        case .loading:
            return
        case .loaded:
            resetUnloadTimer()
            return
        case .error:
            // Allow retries after a failed load instead of getting stuck forever.
            unloadModel()
        case .unloaded:
            break
        }

        status = .loading(progress: 0.0)

        do {
            let ctx = UInt32(Self.contextSize(for: modelId))
            let tuning = LocalModelTuning.load(for: modelId)

            // Run the heavy llama.cpp init + warmup off the main thread so the
            // UI is never blocked. ModelLoadCoordinator.beginLoading holds an
            // NSLock for the duration — that is fine on a background thread.
            let capturedModelId = modelId
            let loaded: (bridge: LlamaCppBridge, modelURL: URL) = try await Task.detached(priority: .userInitiated) {
                try ModelLoadCoordinator.shared.beginLoading(
                    owner: .localSession, modelId: capturedModelId
                ) {
                    let modelURL = try LocalModelFileResolver.resolveModelURL(
                        for: capturedModelId,
                        logPrefix: "[LocalModelSession]"
                    )
                    let modelPath = modelURL.path
                    let b = try LlamaCppBridge(
                        modelPath: modelPath,
                        contextSize: ctx,
                        threads: Int32(tuning.threads),
                        batch: UInt32(tuning.batch),
                        flashAttention: false,
                        useMetal: tuning.useMetal
                    )
                    return (b, modelURL)
                }
            }.value

            bridge = loaded.bridge
            status = .loading(progress: 0.8)

            currentModelURL = loaded.modelURL
            status = .loaded(
                contextSize: Int(ctx),
                memoryMB: getMemoryUsageMB()
            )

            resetUnloadTimer()
            print("[LocalModelSession] Model ready: \(modelId)")
        } catch {
            status = .error(error.localizedDescription)
            print("[LocalModelSession] Load failed: \(error)")
        }
    }

    func unloadModel() {
        unloadTimer?.invalidate()
        unloadTimer = nil
        bridge = nil
        currentModelURL = nil
        status = .unloaded
        print("[LocalModelSession] Model unloaded: \(modelId)")
    }

    func closeSession() {
        cancelGeneration()
        unloadModel()
    }

    func resetUnloadTimer() {
        unloadTimer?.invalidate()
        unloadTimer = Timer.scheduledTimer(withTimeInterval: unloadDelay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.unloadModel()
            }
        }
    }

    func generate(
        prompt: String,
        config: SamplingConfig = .coding,
        onToken: @escaping (String) -> Void
    ) async throws -> String {
        if modelId == appleModelId {
            throw NSError(
                domain: "AppleFoundationLocalModel",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Apple-on-device körs via LocalChatEngine och kan inte genereras direkt via llama.cpp-sessionen."]
            )
        }

        resetUnloadTimer()

        guard let bridge = bridge else {
            throw LlamaError.modelNotLoaded
        }

        let ctxSize = Self.contextSize(for: modelId)
        let safeMaxTokens = safeMaxTokensForPrompt(
            prompt: prompt,
            requestedMaxTokens: config.maxTokens,
            contextSize: ctxSize
        )
        if safeMaxTokens < 16 {
            throw NSError(
                domain: "LlamaCppBridge",
                code: 10,
                userInfo: [NSLocalizedDescriptionKey: "Prompten är för lång för vald lokal kontextstorlek (\(ctxSize)). Minska historik eller öka context size."]
            )
        }

        return try await Task.detached(priority: .userInitiated) {
            var attempt = 0
            let maxAttempts = 3
            while attempt < maxAttempts {
                try Task.checkCancellation()

                var nsError: NSError?
                let result = bridge.generate(
                    withPrompt: prompt,
                    maxTokens: Int32(safeMaxTokens),
                    temperature: config.temperature,
                    topP: config.topP,
                    onToken: { token in
                        if let t = token {
                            onToken(t)
                        }
                    },
                    error: &nsError
                )

                if let nsError = nsError {
                    let isBusy = (nsError.domain == "LlamaCppBridge" && nsError.code == 8)
                    if isBusy && attempt < 2 {
                        attempt += 1
                        try await Task.sleep(nanoseconds: 350_000_000)
                        continue
                    }
                    throw nsError
                }

                return result
            }
            // Retry loop exhausted without generating a response.
            throw NSError(
                domain: "LlamaCppBridge",
                code: 9,
                userInfo: [NSLocalizedDescriptionKey: "Lokal modell svarade inte efter \(maxAttempts) försök. Försök igen."]
            )
        }.value
    }

    func cancelGeneration() {
        if modelId == appleModelId { return }
        bridge?.cancelGeneration()
    }

    private func loadAppleFoundationModel() {
        status = .loaded(
            contextSize: Self.contextSize(for: modelId),
            memoryMB: getMemoryUsageMB()
        )
        resetUnloadTimer()
    }

    static func contextSize(for modelId: String) -> Int {
        // Keep enough room for prompt + RAG/web context while staying mobile-safe.
        let key = "ikarus_local_ctx_\(modelId)"
        let stored = UserDefaults.standard.integer(forKey: key)
        let maxContext = modelId == "apple-on-device" ? 32_768 : 8_192
        if stored > 0 { return min(max(stored, 1024), maxContext) }
        return modelId == "apple-on-device" ? 8_192 : 4_096
    }

    private func safeMaxTokensForPrompt(
        prompt: String,
        requestedMaxTokens: Int,
        contextSize: Int
    ) -> Int {
        // Conservative tokenizer estimate for llama/Qwen chat text.
        // We intentionally over-estimate prompt token usage to avoid ggml aborts.
        let approxPromptTokens = max(1, Int(Double(prompt.count) / 2.0))
        let reservedForRuntime = max(256, contextSize / 8)
        let available = max(0, contextSize - approxPromptTokens - reservedForRuntime)
        let requestCap = max(32, contextSize / 2)
        let clamped = min(requestedMaxTokens, min(available, requestCap))
        return max(0, clamped)
    }

    private func getMemoryUsageMB() -> Int {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4

        let kerr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }

        guard kerr == KERN_SUCCESS else { return 0 }
        return Int(info.resident_size) / (1024 * 1024)
    }
}

@MainActor
final class LocalModelSessionStore {
    static let shared = LocalModelSessionStore()

    private var sessions: [String: LocalModelSession] = [:]

    func session(for modelId: String) -> LocalModelSession {
        if let existing = sessions[modelId] {
            return existing
        }
        let session = LocalModelSession(modelId: modelId)
        sessions[modelId] = session
        return session
    }

    func closeSession(for modelId: String) {
        sessions[modelId]?.closeSession()
        sessions.removeValue(forKey: modelId)
    }

    func prepareForLoading(modelId: String) {
        for (id, session) in sessions {
            guard id != modelId else { continue }
            session.closeSession()
        }
        sessions = sessions.filter { $0.key == modelId }
    }

    func closeAll() {
        for session in sessions.values {
            session.closeSession()
        }
        sessions.removeAll()
    }
}
