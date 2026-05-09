import SwiftUI
import AVFoundation

// MARK: - VoiceModeView
/// Helskärms röstläge med animerad waveform, live-transkription och teal IkarusOrb.
struct VoiceModeView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var isActive: Bool
    @StateObject private var gemini = GeminiService.shared
    @StateObject private var elevenLabs = ElevenLabsService.shared

    // MARK: Voice State
    enum VoiceState: Equatable {
        case idle
        case requestingPermission
        case listening
        case processing
        case speaking
        case error(String)
    }

    @State private var voiceState: VoiceState = .idle
    @State private var liveText: String = ""
    @State private var amplitudes: [CGFloat] = Array(repeating: 0.15, count: 28)
    @State private var orbScale: CGFloat = 1.0
    @State private var orbPulse: Bool = false
    @State private var waveTimer: Timer? = nil
    @State private var historyMessages: [VoiceMessage] = []
    @State private var lastUserText = ""
    @State private var currentTask: Task<Void, Never>? = nil

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")
    private let errorColor  = Color(hex: "FF3B30")

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer()
                orbSection
                Spacer().frame(height: 28)
                transcriptSection
                Spacer()
                if !historyMessages.isEmpty { historySection }
                controlRow.padding(.bottom, 40)
            }
        }
        .onAppear {
            requestMicrophoneAndStart()
        }
        .onDisappear {
            stopAll()
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack {
            Button { dismissVoice() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(textMuted)
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Text(stateLabel)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(stateColor)
                .animation(.easeInOut(duration: 0.3), value: stateLabel)
            Spacer()
            Button {
                // Only allow retry from error or idle
                if case .error = voiceState { requestMicrophoneAndStart() }
                else if voiceState == .idle { requestMicrophoneAndStart() }
            } label: {
                Image(systemName: "arrow.clockwise.circle")
                    .font(.system(size: 18))
                    .foregroundColor(
                        (voiceState == .idle || { if case .error = voiceState { return true }; return false }())
                            ? textMuted : textFaint
                    )
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - Orb + Waveform
    private var orbSection: some View {
        VStack(spacing: 28) {
            ZStack {
                // Outermost ambient glow — pulses when listening
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                orbGlowColor.opacity(voiceState == .listening ? 0.14 : 0.06),
                                orbGlowColor.opacity(0.03),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 30,
                            endRadius: 130
                        )
                    )
                    .frame(width: 240, height: 240)
                    .scaleEffect(orbPulse ? 1.08 : 0.96)
                    .animation(
                        (voiceState == .listening || voiceState == .speaking)
                            ? .easeInOut(duration: 3.2).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.4),
                        value: orbPulse
                    )

                // Mid glow ring
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                orbGlowColor.opacity(voiceState == .listening ? 0.30 : 0.15),
                                orbGlowColor.opacity(0.08),
                                orbGlowColor.opacity(voiceState == .listening ? 0.30 : 0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .frame(width: 160, height: 160)
                    .scaleEffect(orbPulse ? 1.04 : 0.98)
                    .animation(
                        (voiceState == .listening || voiceState == .speaking)
                            ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true).delay(0.3)
                            : .easeOut(duration: 0.4),
                        value: orbPulse
                    )

                // Main orb
                Circle()
                    .fill(
                        LinearGradient(
                            colors: orbGradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)
                    .scaleEffect(orbScale)
                    .shadow(color: orbGlowColor.opacity(0.3), radius: 20, x: 0, y: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: orbScale)

                // Inner highlight — sphere depth
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.30), Color.white.opacity(0)],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: 50
                        )
                    )
                    .frame(width: 60, height: 60)
                    .offset(x: -8, y: -10)
                    .allowsHitTesting(false)

                // Center icon/indicator
                orbCenterContent
            }

            // Waveform bars
            waveformView
        }
    }

    @ViewBuilder
    private var orbCenterContent: some View {
        switch voiceState {
        case .processing:
            ProgressView()
                .scaleEffect(1.2)
                .tint(.white.opacity(0.92))
        case .error:
            Image(systemName: "exclamationmark")
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(.white.opacity(0.92))
        default:
            Text("ι")
                .font(.system(size: 36, weight: .regular))
                .foregroundColor(.white.opacity(0.92))
        }
    }

    private var waveformView: some View {
        HStack(spacing: 4) {
            ForEach(0..<amplitudes.count, id: \.self) { i in
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                orbGlowColor.opacity(0.35 + Double(amplitudes[i]) * 0.55),
                                orbGlowColor.opacity(0.15 + Double(amplitudes[i]) * 0.35)
                            ],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                    )
                    .frame(width: 3, height: max(4, amplitudes[i] * 48))
                    .animation(.spring(response: 0.25, dampingFraction: 0.65), value: amplitudes[i])
            }
        }
        .frame(height: 52)
    }

    // MARK: - Transcript
    private var transcriptSection: some View {
        VStack(spacing: 8) {
            if case .error(let msg) = voiceState {
                VStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(errorColor)
                        .font(.system(size: 20))
                    Text(msg)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(errorColor)
                        .multilineTextAlignment(.center)
                        .lineLimit(4)
                }
                .padding(.horizontal, 32)
                .transition(.opacity)
            } else if !liveText.isEmpty {
                Text(liveText)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.2), value: liveText)
            } else {
                Text(placeholderText)
                    .font(.system(size: 16))
                    .foregroundColor(textFaint)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .frame(minHeight: 80)
        .animation(.easeInOut(duration: 0.25), value: voiceState == .idle)
    }

    private var placeholderText: String {
        switch voiceState {
        case .idle:               return "Tryck på mikrofonen för att prata"
        case .requestingPermission: return "Begär tillstånd..."
        case .listening:          return "Lyssnar..."
        case .processing:         return "Tänker..."
        case .speaking:           return "Svarar..."
        case .error:              return ""
        }
    }

    // MARK: - History
    private var historySection: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(historyMessages.suffix(4)) { msg in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(msg.isUser ? Color(hex: "E8E7E3") : teal.opacity(0.15))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Image(systemName: msg.isUser ? "person.fill" : "sparkles")
                                    .font(.system(size: 10))
                                    .foregroundColor(msg.isUser ? textMuted : teal)
                            )
                        Text(msg.text)
                            .font(.system(size: 13))
                            .foregroundColor(textMuted)
                            .lineLimit(2)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal, 16)
        }
        .frame(maxHeight: 160)
    }

    // MARK: - Control Row
    private var controlRow: some View {
        HStack(spacing: 36) {
            // Mute button (placeholder – no-op for now)
            controlButton(
                icon: "mic.slash",
                label: "Stum",
                color: textMuted,
                bg: Color(hex: "E8E7E3"),
                action: {}
            )

            // Main mic / stop button
            Button { handleMainButtonTap() } label: {
                ZStack {
                    Circle()
                        .fill(mainButtonColor)
                        .frame(width: 72, height: 72)
                        .shadow(
                            color: voiceState == .listening ? teal.opacity(0.4) : .clear,
                            radius: 14, x: 0, y: 4
                        )
                    // Pulse ring when listening
                    if voiceState == .listening {
                        Circle()
                            .stroke(teal.opacity(0.35), lineWidth: 2)
                            .frame(width: 72, height: 72)
                            .scaleEffect(orbPulse ? 1.25 : 1.0)
                            .opacity(orbPulse ? 0 : 0.6)
                            .animation(
                                .easeOut(duration: 1.2).repeatForever(autoreverses: false),
                                value: orbPulse
                            )
                    }
                    Image(systemName: mainButtonIcon)
                        .font(.system(size: 26))
                        .foregroundColor(voiceState == .listening ? .white : textPrimary)
                }
            }
            .buttonStyle(.plain)
            .disabled(voiceState == .processing || voiceState == .requestingPermission)

            // End call button
            controlButton(
                icon: "phone.down.fill",
                label: "Avsluta",
                color: Color(hex: "FF3B30"),
                bg: Color(hex: "FF3B30").opacity(0.12),
                action: { dismissVoice() }
            )
        }
        .padding(.top, 20)
    }

    private func controlButton(
        icon: String,
        label: String,
        color: Color,
        bg: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle().fill(bg).frame(width: 52, height: 52)
                    Image(systemName: icon).font(.system(size: 20)).foregroundColor(color)
                }
                Text(label).font(.system(size: 11)).foregroundColor(color)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Dynamic Styling
    private var orbGlowColor: Color {
        switch voiceState {
        case .speaking: return Color(hex: "34C759")
        case .error:    return errorColor
        default:        return teal
        }
    }

    private var orbGradientColors: [Color] {
        switch voiceState {
        case .speaking:
            return [Color(hex: "5BDA75"), Color(hex: "1E7A34")]
        case .error:
            return [Color(hex: "FF6B6B"), Color(hex: "CC2200")]
        default:
            return [Color(hex: "4AB0B6"), Color(hex: "1A5A5F")]
        }
    }

    private var mainButtonColor: Color {
        switch voiceState {
        case .listening:  return teal
        case .processing: return Color(hex: "E8E7E3")
        default:          return Color(hex: "E8E7E3")
        }
    }

    private var mainButtonIcon: String {
        switch voiceState {
        case .listening:  return "stop.fill"
        case .processing: return "ellipsis"
        case .speaking:   return "stop.fill"
        default:          return "mic.fill"
        }
    }

    private var stateLabel: String {
        switch voiceState {
        case .idle:                 return "Röstläge"
        case .requestingPermission: return "Tillstånd..."
        case .listening:            return "Lyssnar"
        case .processing:           return "Tänker..."
        case .speaking:             return "Svarar"
        case .error:                return "Fel"
        }
    }

    private var stateColor: Color {
        switch voiceState {
        case .idle:                 return textFaint
        case .requestingPermission: return textMuted
        case .listening:            return teal
        case .processing:           return Color(hex: "FF9F0A")
        case .speaking:             return Color(hex: "34C759")
        case .error:                return errorColor
        }
    }

    // MARK: - Permission + Start
    private func requestMicrophoneAndStart() {
        voiceState = .requestingPermission

        AVAudioApplication.requestRecordPermission { granted in
            DispatchQueue.main.async {
                if granted {
                    self.startListening()
                } else {
                    withAnimation {
                        self.voiceState = .error(
                            "Mikrofonåtkomst nekades.\nGå till Inställningar → Ikarus → Mikrofon och aktivera åtkomst."
                        )
                    }
                }
            }
        }
    }

    // MARK: - Listening
    private func startListening() {
        currentTask?.cancel()
        currentTask = Task {
            do {
                try await gemini.startRecording()
                guard !Task.isCancelled else { return }
                withAnimation {
                    voiceState = .listening
                    orbPulse = true
                    orbScale = 1.08
                    liveText = ""
                }
                startWaveAnimation()
            } catch {
                guard !Task.isCancelled else { return }
                withAnimation {
                    voiceState = .error(friendlyError(error))
                    orbPulse = false
                    orbScale = 1.0
                }
                stopWaveAnimation()
            }
        }
    }

    private func handleMainButtonTap() {
        switch voiceState {
        case .listening:
            stopAndProcess()
        case .speaking:
            // Interrupt AI speech, go back to listening
            elevenLabs.stopSpeaking()
            stopWaveAnimation()
            startListening()
        case .idle, .error:
            requestMicrophoneAndStart()
        default:
            break
        }
    }

    private func stopAndProcess() {
        stopWaveAnimation()
        withAnimation {
            orbScale = 1.0
            orbPulse = false
            voiceState = .processing
            liveText = "Transkriberar..."
        }

        currentTask?.cancel()
        currentTask = Task {
            do {
                let userText = try await gemini.stopRecording()
                guard !Task.isCancelled else { return }

                withAnimation { liveText = userText.isEmpty ? "..." : userText }
                historyMessages.append(VoiceMessage(text: userText, isUser: true))

                withAnimation { liveText = "Tänker..." }
                let answer = try await gemini.generateVoiceAnswer(userText: userText)
                guard !Task.isCancelled else { return }

                // Switch to speaking state and show the answer text
                withAnimation {
                    voiceState = .speaking
                    liveText = answer
                }
                startWaveAnimation(intensity: 0.55)
                historyMessages.append(VoiceMessage(text: answer, isUser: false))

                // Speak via ElevenLabs (best effort - fall back gracefully if no API key)
                let elevenLabsKey = KeychainService.shared.get("IKARUS_ELEVENLABS_KEY") ?? ""
                if elevenLabsKey.isEmpty {
                    // No ElevenLabs key - wait a bit so user can read the answer, then loop
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                } else {
                    do {
                        try await elevenLabs.playSpeech(text: answer)
                    } catch is CancellationError {
                        // User interrupted - stop wave and return
                        stopWaveAnimation()
                        return
                    } catch {
                        // TTS failed silently - user still sees the text
                    }
                }

                guard !Task.isCancelled else { return }

                await MemorySystem.shared.autoExtract(from: answer, userMessage: userText)

                stopWaveAnimation()
                startListening()
                withAnimation { liveText = "" }
            } catch is CancellationError {
                // Task cancelled - clean up quietly
                stopWaveAnimation()
            } catch {
                guard !Task.isCancelled else { return }
                stopWaveAnimation()
                withAnimation {
                    voiceState = .error(friendlyError(error))
                    orbPulse = false
                    orbScale = 1.0
                }
            }
        }
    }

    private func dismissVoice() {
        stopAll()
        isActive = false
        dismiss()
    }

    private func stopAll() {
        currentTask?.cancel()
        currentTask = nil
        waveTimer?.invalidate()
        waveTimer = nil
        elevenLabs.stopSpeaking()
        // Stop recorder if running
        Task { @MainActor in
            if gemini.isRecording {
                _ = try? await gemini.stopRecording()
            }
            // Deactivate audio session
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        voiceState = .idle
        orbPulse = false
        orbScale = 1.0
        amplitudes = Array(repeating: 0.15, count: 28)
    }

    // MARK: - Wave Animation
    private func startWaveAnimation(intensity: CGFloat = 1.0) {
        waveTimer?.invalidate()
        // Schedule on main run loop so it fires reliably
        let timer = Timer(timeInterval: 0.08, repeats: true) { _ in
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.07)) {
                    self.amplitudes = self.amplitudes.map { _ in CGFloat.random(in: 0.12...intensity) }
                    let avg = self.amplitudes.reduce(0, +) / CGFloat(self.amplitudes.count)
                    self.orbScale = 1.0 + avg * 0.18
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        waveTimer = timer
    }

    private func stopWaveAnimation() {
        waveTimer?.invalidate()
        waveTimer = nil
        withAnimation(.easeOut(duration: 0.4)) {
            amplitudes = Array(repeating: 0.15, count: 28)
            orbScale = 1.0
        }
    }

    // MARK: - Error Helpers
    private func friendlyError(_ error: Error) -> String {
        if let e = error as? GeminiError {
            return e.localizedDescription ?? "Okänt Gemini-fel"
        }
        if let e = error as? ElevenLabsError {
            return e.localizedDescription ?? "Okänt TTS-fel"
        }
        let desc = error.localizedDescription
        if desc.contains("microphone") || desc.contains("mikrofon") {
            return "Mikrofonåtkomst saknas. Kontrollera Inställningar."
        }
        if desc.contains("network") || desc.contains("internet") || desc.contains("connection") {
            return "Nätverksfel. Kontrollera din internetanslutning."
        }
        return desc
    }
}

// MARK: - VoiceMessage
struct VoiceMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

#Preview {
    VoiceModeView(isActive: .constant(true))
}
