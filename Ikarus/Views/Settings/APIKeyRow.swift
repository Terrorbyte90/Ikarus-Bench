import SwiftUI

struct APIKeyRow: View {
    let provider: String
    let icon: String
    let iconColor: Color
    var keychainKey: String? = nil
    @Binding var apiKey: String
    @State private var isEditing = false
    @State private var isRevealed = false
    @State private var draft = ""
    @FocusState private var isFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    private var maskedKey: String {
        guard !apiKey.isEmpty else { return "" }
        let suffix = String(apiKey.suffix(4))
        return "••••••••" + suffix
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Provider icon
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundColor(iconColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(provider)
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                    Text(apiKey.isEmpty ? "Ingen nyckel" : maskedKey)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(apiKey.isEmpty ? textFaint : textMuted)
                }

                Spacer()

                // Status dot
                Circle()
                    .fill(apiKey.isEmpty ? Color(hex: "D1D1D6") : Color(hex: "34C759"))
                    .frame(width: 8, height: 8)

                // Edit button
                Button(action: {
                    draft = apiKey
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isEditing = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        isFocused = true
                    }
                }) {
                    Text(apiKey.isEmpty ? "Lägg till" : "Redigera")
                        .font(.system(size: 13))
                        .foregroundColor(teal)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)

            // Inline editor
            if isEditing {
                Divider().padding(.leading, 62)

                HStack(spacing: 10) {
                    Group {
                        if isRevealed {
                            TextField("API-nyckel", text: $draft)
                        } else {
                            SecureField("API-nyckel", text: $draft)
                        }
                    }
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(textPrimary)
                    .focused($isFocused)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                    Button(action: { isRevealed.toggle() }) {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .font(.system(size: 14))
                            .foregroundColor(textFaint)
                    }

                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            isEditing = false
                        }
                    }) {
                        Text("Avbryt")
                            .font(.system(size: 13))
                            .foregroundColor(textMuted)
                    }

                    Button(action: {
                        apiKey = draft
                        if let keychainKey {
                            _ = KeychainService.shared.set(keychainKey, value: draft)
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            isEditing = false
                        }
                    }) {
                        Text("Spara")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(teal)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .top)),
                    removal: .opacity.combined(with: .move(edge: .top))
                ))
            }
        }
        .onAppear {
            if let keychainKey, apiKey.isEmpty {
                apiKey = KeychainService.shared.get(keychainKey) ?? ""
            }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        APIKeyRow(
            provider: "OpenAI",
            icon: "sparkles",
            iconColor: Color(hex: "10A37F"),
            apiKey: .constant("sk-proj-abc123xyz")
        )
        Divider().padding(.leading, 62)
        APIKeyRow(
            provider: "Anthropic",
            icon: "a.circle",
            iconColor: Color(hex: "CC785C"),
            apiKey: .constant("")
        )
    }
    .background(Color.white)
    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    .padding()
    .background(Color(hex: "F9F9F9"))
}
