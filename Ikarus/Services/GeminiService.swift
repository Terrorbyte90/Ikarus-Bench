import Foundation
import AVFoundation

@MainActor
class GeminiService: ObservableObject {
    static let shared = GeminiService()
    
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_GEMINI_KEY") ?? ""
    }

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    @Published var isRecording: Bool = false
    @Published var transcribedText: String = ""
    
    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession
    
    private init() {
        audioSession = AVAudioSession.sharedInstance()
    }
    
    func startRecording() async throws {
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true)
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("recording.m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        audioRecorder = try AVAudioRecorder(url: tempURL, settings: settings)
        audioRecorder?.record()
        isRecording = true
    }
    
    func stopRecording() async throws -> String {
        audioRecorder?.stop()
        audioRecorder = nil
        isRecording = false

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("recording.m4a")
        guard FileManager.default.fileExists(atPath: tempURL.path) else {
            throw GeminiError.requestFailed
        }
        let audioData = try Data(contentsOf: tempURL)
        let base64Audio = audioData.base64EncodedString()

        return try await transcribeAudio(base64Audio: base64Audio)
    }
    
    func transcribeAudio(base64Audio: String) async throws -> String {
        guard isConfigured else { throw GeminiError.missingAPIKey }
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": "Transkribera följande ljud till text. Svara endast med transkriberingen:"],
                        [
                            "inline_data": [
                                "mime_type": "audio/mp4",
                                "data": base64Audio
                            ]
                        ]
                    ]
                ]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GeminiError.requestFailed
        }
        
        let result = try JSONDecoder().decode(GeminiResponse.self, from: data)
        let text = result.candidates.first?.content.parts.first?.text ?? ""
        transcribedText = text
        return text
    }

    func generateVoiceAnswer(userText: String) async throws -> String {
        guard isConfigured else { throw GeminiError.missingAPIKey }
        let memory = MemorySystem.shared.relevantContext(for: userText, limit: 8)
        let system = """
        \(SystemPrompts.voice)

        Du är Ikarus i röstläge med samma kunskap, minnen och verktygsmedvetenhet som textchatten.
        Använd relevanta minnen om de finns. Om användaren ber om kod, GitHub, nyheter eller filer: svara kort vad du kan göra i appen och vad nästa steg är.
        \(memory)
        """

        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")

        let body: [String: Any] = [
            "system_instruction": [
                "parts": [["text": system]]
            ],
            "contents": [
                [
                    "role": "user",
                    "parts": [["text": userText]]
                ]
            ],
            "generationConfig": [
                "temperature": 0.45,
                "maxOutputTokens": 900
            ],
            "tools": [
                ["google_search": [:]]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw GeminiError.requestFailed
        }
        let result = try JSONDecoder().decode(GeminiResponse.self, from: data)
        return result.candidates.first?.content.parts.compactMap(\.text).joined(separator: "\n") ?? ""
    }
}

struct GeminiResponse: Codable {
    let candidates: [GeminiCandidate]
}

struct GeminiCandidate: Codable {
    let content: GeminiContent
}

struct GeminiContent: Codable {
    let parts: [GeminiPart]
}

struct GeminiPart: Codable {
    let text: String?
}

enum GeminiError: Error {
    case missingAPIKey
    case requestFailed
    case decodingError
}

extension GeminiError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Gemini API-nyckel saknas. Lägg in den i Inställningar."
        case .requestFailed:
            return "Gemini kunde inte behandla röstförfrågan."
        case .decodingError:
            return "Kunde inte tolka Gemini-svaret."
        }
    }
}
