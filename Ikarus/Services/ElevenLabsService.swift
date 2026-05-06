import Foundation
import AVFoundation

@MainActor
class ElevenLabsService: NSObject, ObservableObject {
    static let shared = ElevenLabsService()
    
    private let baseURL = "https://api.elevenlabs.io/v1"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_ELEVENLABS_KEY") ?? ""
    }
    
    @Published var isSpeaking: Bool = false
    
    private var audioPlayer: AVAudioPlayer?
    
    private override init() {}
    
    func textToSpeech(text: String, voiceId: String = "EXAVITQu4vr4xnSDxMaL") async throws -> Data {
        let url = URL(string: "\(baseURL)/text-to-speech/\(voiceId)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        
        let body: [String: Any] = [
            "text": text,
            "model_id": "eleven_multilingual_v2",
            "output_format": "mp3_44100_128"
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ElevenLabsError.requestFailed
        }
        
        return data
    }
    
    func playSpeech(text: String, voiceId: String = "EXAVITQu4vr4xnSDxMaL") async throws {
        isSpeaking = true
        defer { isSpeaking = false }
        
        let audioData = try await textToSpeech(text: text, voiceId: voiceId)
        
        try await withCheckedThrowingContinuation { continuation in
            do {
                audioPlayer = try AVAudioPlayer(data: audioData)
                audioPlayer?.delegate = self
                audioPlayer?.play()
                continuation.resume()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    func stopSpeaking() {
        audioPlayer?.stop()
        isSpeaking = false
    }
    
    func fetchVoices() async throws -> [ElevenLabsVoice] {
        let url = URL(string: "\(baseURL)/voices")!
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(ElevenLabsVoicesResponse.self, from: data)
        return response.voices
    }
}

struct ElevenLabsVoice: Identifiable, Codable {
    var id: String { voiceId }
    let voiceId: String
    let name: String
    let category: String
    
    enum CodingKeys: String, CodingKey {
        case voiceId = "voice_id"
        case name
        case category
    }
}

struct ElevenLabsVoicesResponse: Codable {
    let voices: [ElevenLabsVoice]
}

enum ElevenLabsError: Error {
    case requestFailed
    case playbackFailed
}

extension ElevenLabsService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            isSpeaking = false
        }
    }
}
