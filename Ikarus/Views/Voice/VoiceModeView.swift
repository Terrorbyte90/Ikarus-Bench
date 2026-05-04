import SwiftUI
import AVFoundation

struct VoiceModeView: View {
    @StateObject private var elevenLabsService = ElevenLabsService.shared
    @StateObject private var geminiService = GeminiService.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var isListening = false
    @State private var isSpeaking = false
    @State private var transcript = ""
    @State private var response = ""
    @State private var error: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 32) {
                Spacer()
                
                // Status text
                statusText
                
                // Transcript
                if !transcript.isEmpty {
                    transcriptView
                }
                
                // Response
                if !response.isEmpty {
                    responseView
                }
                
                // Error
                if let error = error {
                    Text(error)
                        .font(.system(size: 14))
                        .foregroundColor(Theme.error)
                        .padding()
                        .background(Theme.errorBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                }
                
                Spacer()
                
                // Voice button
                voiceButton
                
                Spacer()
            }
            .navigationTitle("Röstläge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Avsluta") {
                        stopAll()
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Status Text
    
    private var statusText: some View {
        Text(statusMessage)
            .font(.title3)
            .fontWeight(.medium)
            .foregroundColor(Theme.textSecondary)
    }
    
    private var statusMessage: String {
        if isListening {
            return "Lyssnar..."
        } else if isSpeaking {
            return "Ikarus pratar..."
        } else if !transcript.isEmpty {
            return "Bearbetar..."
        } else {
            return "Tryck för att prata"
        }
    }
    
    // MARK: - Transcript View
    
    private var transcriptView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Du sa:")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.textMuted)
            
            Text(transcript)
                .font(.system(size: 16))
                .foregroundColor(Theme.textPrimary)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.inputBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal)
    }
    
    // MARK: - Response View
    
    private var responseView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ikarus:")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.primary)
            
            Text(response)
                .font(.system(size: 16))
                .foregroundColor(Theme.textPrimary)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.thinkingBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal)
    }
    
    // MARK: - Voice Button
    
    private var voiceButton: some View {
        Button(action: toggleListening) {
            ZStack {
                // Outer ring animation
                if isListening {
                    Circle()
                        .stroke(Theme.primary.opacity(0.3), lineWidth: 4)
                        .frame(width: 100, height: 100)
                        .scaleEffect(pulseScale)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isListening)
                }
                
                // Main button
                Circle()
                    .fill(isListening ? Theme.error : Theme.voiceButton)
                    .frame(width: 80, height: 80)
                    .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
                
                // Icon
                Image(systemName: isListening ? "mic.fill" : "mic")
                    .font(.system(size: 32))
                    .foregroundColor(.white)
            }
        }
    }
    
    private var pulseScale: CGFloat {
        isListening ? 1.2 : 1.0
    }
    
    // MARK: - Actions
    
    private func toggleListening() {
        if isListening {
            Task {
                await stopListening()
            }
        } else {
            startListening()
        }
    }
    
    private func startListening() {
        error = nil
        isListening = true
        
        Task {
            do {
                try await geminiService.startRecording()
                // Recording started, wait for user to stop
            } catch {
                self.error = "Kunde inte starta inspelning: \(error.localizedDescription)"
                isListening = false
            }
        }
    }
    
    private func stopListening() async {
        do {
            transcript = try await geminiService.stopRecording()
            isListening = false
            
            if !transcript.isEmpty {
                await processTranscript()
            }
        } catch {
            self.error = "Kunde inte stoppa inspelning: \(error.localizedDescription)"
            isListening = false
        }
    }
    
    private func processTranscript() async {
        // Here we would send the transcript to OpenRouter and get a response
        // For now, just simulate a response
        response = "Jag förstod: \(transcript). Detta är ett exempel på svar."
        
        // Speak the response
        await speakResponse()
    }
    
    private func speakResponse() async {
        isSpeaking = true
        
        do {
            try await elevenLabsService.playSpeech(text: response)
            isSpeaking = false
        } catch {
            self.error = "Kunde inte tala: \(error.localizedDescription)"
            isSpeaking = false
        }
    }
    
    private func stopAll() {
        Task {
            await stopListening()
        }
        elevenLabsService.stopSpeaking()
    }
}

#Preview {
    VoiceModeView()
}
