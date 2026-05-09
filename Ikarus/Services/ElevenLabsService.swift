import Foundation
import AVFoundation

// MARK: - ElevenLabsError
enum ElevenLabsError: LocalizedError {
    case missingAPIKey
    case requestFailed(statusCode: Int, message: String)
    case playbackFailed(reason: String)
    case timeout

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "ElevenLabs API-nyckel saknas. Lägg in den i Inställningar."
        case .requestFailed(let code, let msg):
            return "ElevenLabs fel \(code): \(msg)"
        case .playbackFailed(let reason):
            return "Uppspelning misslyckades: \(reason)"
        case .timeout:
            return "ElevenLabs svarade inte i tid. Försök igen."
        }
    }
}

// MARK: - ElevenLabsService
@MainActor
class ElevenLabsService: NSObject, ObservableObject {
    static let shared = ElevenLabsService()

    private let baseURL = "https://api.elevenlabs.io/v1"
    private var apiKey: String {
        KeychainService.shared.get("IKARUS_ELEVENLABS_KEY") ?? ""
    }

    @Published var isSpeaking: Bool = false

    private var audioPlayer: AVAudioPlayer?
    /// Continuation used to wait for AVAudioPlayerDelegate callback
    private var playbackContinuation: CheckedContinuation<Void, Error>?

    private override init() {}

    // MARK: - Text-to-Speech

    /// Converts text to MP3 audio data via ElevenLabs API.
    func textToSpeech(text: String, voiceId: String = "EXAVITQu4vr4xnSDxMaL") async throws -> Data {
        guard !apiKey.isEmpty else { throw ElevenLabsError.missingAPIKey }

        guard let url = URL(string: "\(baseURL)/text-to-speech/\(voiceId)") else {
            throw ElevenLabsError.requestFailed(statusCode: 0, message: "Ogiltig URL")
        }

        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")

        let body: [String: Any] = [
            "text": text,
            "model_id": "eleven_multilingual_v2",
            "output_format": "mp3_44100_128",
            "voice_settings": [
                "stability": 0.50,
                "similarity_boost": 0.75
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ElevenLabsError.requestFailed(statusCode: 0, message: "Inget svar från servern")
        }

        guard httpResponse.statusCode == 200 else {
            // Try to extract error message from ElevenLabs JSON body
            let msg: String
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let detail = json["detail"] as? [String: Any],
               let errMsg = detail["message"] as? String {
                msg = errMsg
            } else if let bodyStr = String(data: data, encoding: .utf8), !bodyStr.isEmpty {
                msg = String(bodyStr.prefix(200))
            } else {
                msg = "Okänt fel"
            }
            throw ElevenLabsError.requestFailed(statusCode: httpResponse.statusCode, message: msg)
        }

        return data
    }

    /// Speaks text using ElevenLabs TTS and waits until playback completes.
    func playSpeech(text: String, voiceId: String = "EXAVITQu4vr4xnSDxMaL") async throws {
        // Stop any ongoing speech first
        stopSpeaking()

        isSpeaking = true
        defer {
            // Deactivate audio session and restore for other apps.
            // isSpeaking is set to false by the delegate or stopSpeaking() — not here —
            // to avoid triple state flicker when playback completes normally.
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }

        let audioData = try await textToSpeech(text: text, voiceId: voiceId)

        // Configure audio session for playback (microphone session may still be active)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
        try session.setActive(true)

        // Wait for playback to finish using a continuation resolved by the delegate
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            do {
                let player = try AVAudioPlayer(data: audioData, fileTypeHint: "mp3")
                player.delegate = self
                player.prepareToPlay()
                self.audioPlayer = player
                self.playbackContinuation = continuation
                if !player.play() {
                    self.playbackContinuation = nil
                    continuation.resume(throwing: ElevenLabsError.playbackFailed(reason: "play() returnerade false"))
                }
            } catch {
                self.playbackContinuation = nil
                continuation.resume(throwing: ElevenLabsError.playbackFailed(reason: error.localizedDescription))
            }
        }
    }

    /// Stops ongoing speech playback immediately.
    func stopSpeaking() {
        audioPlayer?.stop()
        audioPlayer = nil
        // If there's a pending continuation (caller waiting for speech to finish), cancel it
        if let cont = playbackContinuation {
            playbackContinuation = nil
            cont.resume(throwing: CancellationError())
        }
        isSpeaking = false
    }

    // MARK: - Voices

    func fetchVoices() async throws -> [ElevenLabsVoice] {
        guard !apiKey.isEmpty else { throw ElevenLabsError.missingAPIKey }

        guard let url = URL(string: "\(baseURL)/voices") else {
            throw ElevenLabsError.requestFailed(statusCode: 0, message: "Ogiltig URL")
        }

        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(ElevenLabsVoicesResponse.self, from: data)
        return response.voices
    }
}

// MARK: - AVAudioPlayerDelegate
extension ElevenLabsService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.audioPlayer = nil
            if let cont = self.playbackContinuation {
                self.playbackContinuation = nil
                if flag {
                    cont.resume()
                } else {
                    cont.resume(throwing: ElevenLabsError.playbackFailed(reason: "Uppspelning avbröts"))
                }
            }
            self.isSpeaking = false
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor in
            self.audioPlayer = nil
            if let cont = self.playbackContinuation {
                self.playbackContinuation = nil
                cont.resume(throwing: ElevenLabsError.playbackFailed(reason: error?.localizedDescription ?? "Avkodningsfel"))
            }
            self.isSpeaking = false
        }
    }
}

// MARK: - Models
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
