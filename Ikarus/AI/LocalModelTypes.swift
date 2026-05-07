import Foundation

struct SamplingConfig {
    var temperature: Float
    var topP: Float
    var maxTokens: Int
    var contextSize: UInt32

    static let coding = SamplingConfig(
        temperature: 0.25,
        topP: 0.9,
        maxTokens: 2048,
        contextSize: 2048
    )
}

enum ModelStatus: Equatable {
    case unloaded
    case loading(progress: Double)
    case loaded(contextSize: Int, memoryMB: Int)
    case error(String)

    static func == (lhs: ModelStatus, rhs: ModelStatus) -> Bool {
        switch (lhs, rhs) {
        case (.unloaded, .unloaded):
            return true
        case (.loading, .loading):
            return false
        case (.loaded, .loaded):
            return false
        case (.error(let left), .error(let right)):
            return left == right
        default:
            return false
        }
    }
}
