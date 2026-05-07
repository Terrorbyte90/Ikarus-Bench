import Foundation

/// iPhone 17-optimerade tuning-parametrar för llama.cpp.
///
/// Läses från UserDefaults via per-modell-nycklar som UI:t skriver till
/// i `LocalModelAdvancedControls`. Defaults matchar tidigare hårdkodade
/// värden i `LlamaCppBridge`, så beteendet är bakåtkompatibelt.
struct LocalModelTuning: Equatable {
    var threads: Int
    var batch: Int
    var flashAttention: Bool
    var useMetal: Bool

    static let `default` = LocalModelTuning(
        threads: 6,
        batch: 128,
        flashAttention: false,
        useMetal: true
    )

    static func load(for modelId: String) -> LocalModelTuning {
        let ud = UserDefaults.standard
        let cpuCap = max(2, min(8, ProcessInfo.processInfo.activeProcessorCount - 2))

        let threads: Int = {
            let v = ud.integer(forKey: "ikarus_local_threads_\(modelId)")
            let raw = (v >= 1 && v <= 8) ? v : Self.default.threads
            return min(raw, cpuCap)
        }()

        let batch: Int = {
            let v = ud.integer(forKey: "ikarus_local_batch_\(modelId)")
            return (v >= 64 && v <= 512) ? v : Self.default.batch
        }()

        // object(forKey:) is nil until user explicitly toggles; then default = on.
        let flashAttention = ud.object(forKey: "ikarus_local_flash_attn_\(modelId)") as? Bool
            ?? Self.default.flashAttention
        let useMetal = ud.object(forKey: "ikarus_local_metal_\(modelId)") as? Bool
            ?? Self.default.useMetal

        return LocalModelTuning(
            threads: threads,
            batch: batch,
            flashAttention: flashAttention,
            useMetal: useMetal
        )
    }
}
