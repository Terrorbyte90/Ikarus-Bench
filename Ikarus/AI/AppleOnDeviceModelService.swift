import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum AppleOnDeviceModelService {
    static func generateResponse(prompt: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            return try await AppleFoundationModelsRunner.generateResponse(prompt: prompt)
        }
        #endif

        throw AppleOnDeviceModelError.frameworkUnavailable
    }
}

enum AppleOnDeviceModelError: LocalizedError {
    case frameworkUnavailable
    case unavailable(String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .frameworkUnavailable:
            return "Apple On-Device kräver Foundation Models-ramverket i iOS 26/macOS 26 SDK eller senare."
        case .unavailable(let reason):
            return "Apple On-Device är inte tillgänglig: \(reason)"
        case .emptyResponse:
            return "Apple On-Device returnerade ett tomt svar."
        }
    }
}

#if canImport(FoundationModels)
@available(iOS 26.0, macOS 26.0, *)
private enum AppleFoundationModelsRunner {
    static func generateResponse(prompt: String) async throws -> String {
        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            throw AppleOnDeviceModelError.unavailable(availabilityDescription(model.availability))
        }

        let instructions = """
        Du är Ikarus, en snabb och hjälpsam lokal AI-assistent.
        Svara alltid på svenska om användaren inte uttryckligen ber om ett annat språk.
        Svara kort, tydligt och konkret.
        Skriv aldrig interna resonemang, <think>-taggar eller rollnamn som User/Assistant.
        """

        let session = LanguageModelSession(instructions: instructions)
        session.prewarm(promptPrefix: nil)

        let response = try await session.respond(to: prompt)
        let content = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { throw AppleOnDeviceModelError.emptyResponse }
        return LocalResponseSanitizer.clean(content)
    }

    private static func availabilityDescription(_ availability: SystemLanguageModel.Availability) -> String {
        switch availability {
        case .available:
            return "redo"
        case .unavailable(let reason):
            return String(describing: reason)
        @unknown default:
            return "okänd orsak"
        }
    }
}
#endif
