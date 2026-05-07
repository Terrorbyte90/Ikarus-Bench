import Foundation

/// Gemensam koordinator för llama.cpp-modell-laddning.
///
/// Både `ModelManager.shared` (iOS/Server-path) och `LocalModelSession` (LocalChat-path)
/// kan försöka ladda en GGUF-modell samtidigt. Utan samordning:
///   * Två llama.cpp-kontexter allokeras samtidigt → OOM på iPhone 17 (~2.7 GB/modell).
///   * Race mellan `bridge = nil` (unload) och `bridge = ...` (load) kan lämna dangling state.
///
/// Denna typ löser båda problemen:
/// 1. **Serialisering:** `lock` hålls under hela load-sekvensen (get-path → init bridge → warmup).
/// 2. **Cross-path unload:** `beginLoading(owner:modelId:)` kallar registrerade unload-handlers
///    för ALLA andra ägare/modeller innan man fortsätter.
///
/// Registrering sker vid init av varje load-path. Unload-handler måste vara synkron
/// (returnerar först när bridge verkligen är nil).
final class ModelLoadCoordinator: @unchecked Sendable {
    static let shared = ModelLoadCoordinator()

    enum Owner: String, Hashable {
        case modelManager       // ModelManager.shared
        case localSession       // LocalModelSession (per modelId)
    }

    /// (owner, modelId) → unload closure.
    /// Closure måste blockera tills bridge är deallocerat.
    private var unloadHandlers: [Key: () -> Void] = [:]
    private let registryLock = NSLock()

    /// Serialiserar hela load-sekvensen över alla paths.
    private let loadLock = NSLock()

    private struct Key: Hashable {
        let owner: Owner
        let modelId: String
    }

    // MARK: — Registrering

    /// Registrera en unload-handler för en viss ägare + modell.
    /// Kalla i init av LocalModelSession / ModelManager-instans.
    func register(owner: Owner, modelId: String, unload: @escaping () -> Void) {
        registryLock.lock(); defer { registryLock.unlock() }
        unloadHandlers[Key(owner: owner, modelId: modelId)] = unload
    }

    func unregister(owner: Owner, modelId: String) {
        registryLock.lock(); defer { registryLock.unlock() }
        unloadHandlers.removeValue(forKey: Key(owner: owner, modelId: modelId))
    }

    // MARK: — Load-serialisering

    /// Anropa INNAN llama.cpp-init. Kör `body` inuti den globala load-locken.
    /// `body` är synkron — håller låset under init + warmup. Kostnad: <2 s typiskt på iPhone 17.
    ///
    /// Innan `body` körs, kallas alla registrerade unload-handlers för OVRIGA ägare/modeller.
    /// Egna (owner+modelId) unloadas INTE — kallaren äger sin egen unload-logik.
    func beginLoading<T>(owner: Owner, modelId: String, body: () throws -> T) rethrows -> T {
        // Steg 1: stäng ner alla andra bridges (utanför load-locket, så vi kan vänta på dem).
        let othersToUnload: [() -> Void] = {
            registryLock.lock(); defer { registryLock.unlock() }
            return unloadHandlers.compactMap { (key, closure) in
                (key.owner == owner && key.modelId == modelId) ? nil : closure
            }
        }()
        for unload in othersToUnload {
            unload()   // synkron; returnerar när bridge=nil
        }

        // Steg 2: serialisera själva init + warmup.
        loadLock.lock(); defer { loadLock.unlock() }
        return try body()
    }
}
