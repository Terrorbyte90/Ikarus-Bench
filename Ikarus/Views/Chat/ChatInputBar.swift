import SwiftUI

struct ChatInputBar: View {
    @Binding var text: String
    @Binding var selectedModel: AIModel
    let isGenerating: Bool
    @Binding var showModelSelector: Bool
    @Binding var showVoiceMode: Bool
    let onSend: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(spacing: 12) {
                // Attachments button
                Button(action: {}) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(Theme.textMuted)
                }
                
                // Model selector button
                Button(action: { showModelSelector = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: selectedModel.iconName)
                            .font(.system(size: 16))
                            .foregroundColor(Theme.primary)
                        
                        Text(selectedModel.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Theme.textSecondary)
                        
                        Image(systemName: "chevron.up")
                            .font(.system(size: 10))
                            .foregroundColor(Theme.textMuted)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.chipBackground)
                    .clipShape(Capsule())
                }
                
                // Text field
                TextField("Fråga vad som helst...", text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont(size: 16))
                    .lineLimit(1...6)
                
                // Voice button
                Button(action: { showVoiceMode = true }) {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.voiceButton)
                        .frame(width: 36, height: 36)
                        .background(Theme.voiceButton.opacity(0.15))
                        .clipShape(Circle())
                }
                
                // Send button
                Button(action: onSend) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(text.isEmpty ? Theme.textMuted : Theme.primary)
                }
                .disabled(text.isEmpty || isGenerating)
            }
            .padding(.horizontal, Theme.sideMargin)
            .padding(.vertical, 10)
            .background(Theme.cardBackground)
        }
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
}
