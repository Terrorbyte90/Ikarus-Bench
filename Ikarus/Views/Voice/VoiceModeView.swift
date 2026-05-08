import SwiftUI

// MARK: - VoiceModeView
/// Helskärms röstläge med animerad waveform, live-transkription och teal IkarusOrb.
struct VoiceModeView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var isActive: Bool
    @StateObject private var gemini = GeminiService.shared

    enum VoiceState {
        case idle, listening, processing, speaking
    }

    @State private var voiceState: VoiceState = .idle
    @State private var liveText: String = ""
    @State private var amplitudes: [CGFloat] = Array(repeating: 0.15, count: 28)
    @State private var orbScale: CGFloat = 1.0
    @State private var orbPulse: Bool = false
    @State private var waveTimer: Timer? = nil
    @State private var historyMessages: [VoiceMessage] = []
    @State private var lastUserText = ""

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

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
        .onAppear { startListening() }
        .onDisappear { stopAll() }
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
                .animation(.easeInOut(duration: 0.3), value: voiceState)
            Spacer()
            Button { startListening() } label: {
                Image(systemName: "arrow.clockwise.circle")
                    .font(.system(size: 18))
                    .foregroundColor(textFaint)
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
                                teal.opacity(voiceState == .listening ? 0.14 : 0.06),
                                teal.opacity(0.03),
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
                        voiceState == .listening
                            ? .easeInOut(duration: 3.2).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.4),
                        value: orbPulse
                    )

                // Mid glow ring
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                teal.opacity(voiceState == .listening ? 0.30 : 0.15),
                                teal.opacity(0.08),
                                teal.opacity(voiceState == .listening ? 0.30 : 0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .frame(width: 160, height: 160)
                    .scaleEffect(orbPulse ? 1.04 : 0.98)
                    .animation(
                        voiceState == .listening
                            ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true).delay(0.3)
                            : .easeOut(duration: 0.4),
                        value: orbPulse
                    )

                // Main orb — living sphere
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "4AB0B6"), Color(hex: "1A5A5F")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)
                    .scaleEffect(orbScale)
                    .shadow(color: teal.opacity(0.3), radius: 20, x: 0, y: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: orbScale)

                // Inner highlight — gives the sphere depth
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

                // Ikarus letter — replaces mic/waveform icon
                if voiceState == .processing {
                    ProgressView()
                        .scaleEffect(1.2)
                        .tint(.white.opacity(0.92))
                } else {
                    Text("ι")
                        .font(.system(size: 36, weight: .regular))
                        .foregroundColor(.white.opacity(0.92))
                }
            }

            // Waveform bars — refined
            HStack(spacing: 4) {
                ForEach(0..<amplitudes.count, id: \.self) { i in
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    teal.opacity(0.35 + Double(amplitudes[i]) * 0.55),
                                    teal.opacity(0.15 + Double(amplitudes[i]) * 0.35)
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
    }

    // MARK: - Transcript
    private var transcriptSection: some View {
        VStack(spacing: 8) {
            if !liveText.isEmpty {
                Text(liveText)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.2), value: liveText)
            } else {
                Text(voiceState == .idle ? "Tryck för att prata" : "Lyssnar...")
                    .font(.system(size: 16))
                    .foregroundColor(textFaint)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .frame(minHeight: 72)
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
            controlButton(icon: "mic.slash", label: "Stum", color: textMuted, bg: Color(hex: "E8E7E3")) {}

            Button { toggleListening() } label: {
                ZStack {
                    Circle()
                        .fill(voiceState == .listening ? teal : Color(hex: "E8E7E3"))
                        .frame(width: 72, height: 72)
                        .shadow(color: voiceState == .listening ? teal.opacity(0.4) : .clear, radius: 14, x: 0, y: 4)
                    Image(systemName: voiceState == .listening ? "stop.fill" : "mic.fill")
                        .font(.system(size: 26))
                        .foregroundColor(voiceState == .listening ? .white : textPrimary)
                }
            }
            .buttonStyle(.plain)

            controlButton(icon: "phone.down.fill", label: "Avsluta", color: Color(hex: "FF3B30"), bg: Color(hex: "FF3B30").opacity(0.12)) { dismissVoice() }
        }
        .padding(.top, 20)
    }

    private func controlButton(icon: String, label: String, color: Color, bg: Color, action: @escaping () -> Void) -> some View {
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

    // MARK: - State Labels
    private var stateLabel: String {
        switch voiceState {
        case .idle:       return "Röstläge"
        case .listening:  return "Lyssnar"
        case .processing: return "Tänker..."
        case .speaking:   return "Svarar"
        }
    }

    private var stateColor: Color {
        switch voiceState {
        case .idle:       return textFaint
        case .listening:  return teal
        case .processing: return Color(hex: "FF9F0A")
        case .speaking:   return Color(hex: "34C759")
        }
    }

    // MARK: - Logic
    private func startListening() {
        Task {
            do {
                try await gemini.startRecording()
            } catch {
                liveText = error.localizedDescription
            }
        }
        voiceState = .listening
        orbPulse = true
        orbScale = 1.08
        startWaveAnimation()
    }

    private func toggleListening() {
        if voiceState == .listening {
            stopWaveAnimation()
            orbScale = 1.0
            orbPulse = false
            voiceState = .processing
            liveText = "Transkriberar..."
            Task {
                do {
                    let userText = try await gemini.stopRecording()
                    lastUserText = userText
                    historyMessages.append(VoiceMessage(text: userText, isUser: true))
                    liveText = "Tänker..."
                    let answer = try await gemini.generateVoiceAnswer(userText: userText)
                    voiceState = .speaking
                    liveText = answer
                    startWaveAnimation(intensity: 0.6)
                    historyMessages.append(VoiceMessage(text: answer, isUser: false))
                    await MemorySystem.shared.autoExtract(from: answer, userMessage: userText)
                    try? await Task.sleep(nanoseconds: 2_200_000_000)
                    stopWaveAnimation()
                    startListening()
                    liveText = ""
                } catch {
                    stopWaveAnimation()
                    voiceState = .idle
                    liveText = error.localizedDescription
                }
            }
        } else {
            startListening()
        }
    }

    private func dismissVoice() {
        stopAll()
        isActive = false
        dismiss()
    }

    private func stopAll() {
        waveTimer?.invalidate()
        waveTimer = nil
        voiceState = .idle
        orbPulse = false
        orbScale = 1.0
        amplitudes = Array(repeating: 0.15, count: 28)
    }

    private func startWaveAnimation(intensity: CGFloat = 1.0) {
        waveTimer?.invalidate()
        waveTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            withAnimation {
                amplitudes = amplitudes.map { _ in CGFloat.random(in: 0.12...intensity) }
                let avg = amplitudes.reduce(0, +) / CGFloat(amplitudes.count)
                orbScale = 1.0 + avg * 0.18
            }
        }
    }

    private func stopWaveAnimation() {
        waveTimer?.invalidate()
        waveTimer = nil
        withAnimation(.easeOut(duration: 0.4)) {
            amplitudes = Array(repeating: 0.15, count: 28)
            orbScale = 1.0
        }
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
