import SwiftUI

struct ChatInputBar: View {
    @Binding var text: String
    @Binding var selectedModel: AIModel
    let isGenerating: Bool
    @Binding var showModelSelector: Bool
    @Binding var showVoiceMode: Bool
    let onSend: () -> Void

    @State private var showAttachments = false

    private let teal = Color(hex: "2A7A7F")
    private let inputBg = Color.white
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        VStack(spacing: 0) {
            // Text field row
            TextField("Fråga vad som helst...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 16))
                .foregroundColor(Color(hex: "1A1A1A"))
                .lineLimit(1...6)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, text.isEmpty ? 0 : 6)

            // Bottom toolbar
            HStack(spacing: 4) {
                // Plus — attachments
                Button(action: { showAttachments = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(textMuted)
                        .frame(width: 36, height: 36)
                }

                // Model circle button
                Button(action: { showModelSelector = true }) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "F2F1EE"))
                            .frame(width: 28, height: 28)
                        Image(systemName: selectedModel.iconName)
                            .font(.system(size: 13))
                            .foregroundColor(teal)
                    }
                }

                Spacer()

                // Filters
                Button(action: {}) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16))
                        .foregroundColor(textMuted)
                        .frame(width: 36, height: 36)
                }

                // Mic
                Button(action: { showVoiceMode = true }) {
                    Image(systemName: "mic")
                        .font(.system(size: 16))
                        .foregroundColor(textMuted)
                        .frame(width: 36, height: 36)
                }

                // Send / Waveform
                Button(action: onSend) {
                    if isGenerating {
                        Image(systemName: "waveform")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(teal)
                            .frame(width: 36, height: 36)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(text.isEmpty ? textMuted : .white)
                            .frame(width: 30, height: 30)
                            .background(
                                Circle()
                                    .fill(text.isEmpty ? Color(hex: "E8E7E3") : teal)
                            )
                    }
                }
                .disabled(text.isEmpty && !isGenerating)
                .padding(.trailing, 4)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(inputBg)
                .shadow(color: Color.black.opacity(0.08), radius: 20, x: 0, y: 4)
        )
    }
}

#Preview {
    ChatInputBar(
        text: .constant(""),
        selectedModel: .constant(AIModel.defaultModel),
        isGenerating: false,
        showModelSelector: .constant(false),
        showVoiceMode: .constant(false),
        onSend: {}
    )
    .padding()
    .background(Color(hex: "F9F9F9"))
}
