import Foundation

// MARK: — Swift wrapper over LlamaCppBridge (Objective-C)
// Handles model loading, context management, token streaming.
// This is a thin layer — no business logic here.

@MainActor
final class LlamaBridge {
    // TODO: `static let shared` was removed — callers should inject or own their
    // own LlamaBridge instances so that multiple sessions can coexist without
    // sharing hidden state.  If you need a single global bridge, own it at the
    // call-site (e.g. in LocalModelSession) rather than here.

    private var bridge: LlamaCppBridge?
    private var isModelLoaded = false

    // MARK: — Model Management

    func loadModel(at url: URL, contextSize: UInt32? = nil) async throws {
        guard !isModelLoaded else {
            print("[LlamaBridge] Model already loaded")
            return
        }
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw LlamaError.modelNotFound(url.path)
        }
        
        let ctxSize = contextSize ?? 4096
        
        let newBridge = try LlamaCppBridge(modelPath: url.path, contextSize: ctxSize)
        self.bridge = newBridge
        self.isModelLoaded = true
        
        print("[LlamaBridge] Model loaded: \(url.lastPathComponent)")
    }
    
    func unloadModel() {
        guard isModelLoaded else { return }

        cancelGeneration()
        bridge = nil
        isModelLoaded = false
        print("[LlamaBridge] Model unloaded")
    }
    
    var loaded: Bool { isModelLoaded }
    
    // MARK: — Generation
    
    func generate(
        prompt: String,
        maxTokens: Int = 1600,
        temperature: Float = 0.25,
        topP: Float = 0.9,
        onToken: @escaping (String) -> Void
    ) throws -> String {
        guard let bridge = bridge else {
            throw LlamaError.modelNotLoaded
        }
        
        var nsError: NSError?
        let result = bridge.generate(
            withPrompt: prompt,
            maxTokens: Int32(maxTokens),
            temperature: temperature,
            topP: topP,
            onToken: { token in
                if let t = token {
                    onToken(t)
                }
            },
            error: &nsError
        )
        
        if let nsError = nsError {
            throw nsError
        }
        
        return result
    }
    
    func cancelGeneration() {
        bridge?.cancelGeneration()
    }
}

// MARK: — Errors

enum LlamaError: Error, LocalizedError {
    case modelNotFound(String)
    case modelNotLoaded
    
    var errorDescription: String? {
        switch self {
        case .modelNotFound(let path): return "Modell hittades inte: \(path)"
        case .modelNotLoaded: return "Modellen är inte laddad"
        }
    }
}
