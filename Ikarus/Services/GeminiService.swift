import Foundation
import AVFoundation

@MainActor
class GeminiService: ObservableObject {
    static let shared = GeminiService()
    
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_GEMINI_KEY") ?? ""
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
        isRecording = false
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("recording.m4a")
        let audioData = try Data(contentsOf: tempURL)
        let base64Audio = audioData.base64EncodedString()
        
        return try await transcribeAudio(base64Audio: base64Audio)
    }
    
    func transcribeAudio(base64Audio: String) async throws -> String {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=\(apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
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
    case requestFailed
    case decodingError
}
