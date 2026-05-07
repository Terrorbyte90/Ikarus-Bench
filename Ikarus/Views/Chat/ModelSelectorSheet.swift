import SwiftUI

struct ModelSelectorSheet: View {
    @Binding var selectedModel: AIModel
    var availableModels: [AIModel] = AIModel.allModels
    var showsThinkingToggle: Bool = true
    @Environment(\.dismiss) var dismiss
    @StateObject private var storage = StorageService.shared
    @State private var searchText = ""

    private let teal = Color(hex: "2A7A7F")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let divider = Color.black.opacity(0.07)

    private var filteredModels: [AIModel] {
        let models = searchText.isEmpty ? availableModels : availableModels.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
        return models.sorted { lhs, rhs in
            if lhs.id == selectedModel.id { return true }
            if rhs.id == selectedModel.id { return false }
            if lhs.isLocal != rhs.isLocal { return lhs.isLocal }
            let lhsIndex = availableModels.firstIndex(of: lhs) ?? 0
            let rhsIndex = availableModels.firstIndex(of: rhs) ?? 0
            return lhsIndex < rhsIndex
        }
    }

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Handle
                Capsule()
                    .fill(Color(hex: "D1D1D6"))
                    .frame(width: 36, height: 4)
                    .padding(.top, 10)
                    .padding(.bottom, 16)

                ZStack {
                    Text("Modeller")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)

                    HStack {
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(textMuted)
                                .frame(width: 28, height: 28)
                                .background(Color(hex: "E8E7E3"))
                                .clipShape(Circle())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

                HStack {
                    Text("Bäst")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(textMuted)
                    Spacer()
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 4)

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(filteredModels) { model in
                            modelRow(model)
                            if model.id != filteredModels.last?.id {
                                Divider()
                                    .background(divider)
                                    .padding(.leading, 64)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
            }
        }
    }

    @ViewBuilder
    private func modelRow(_ model: AIModel) -> some View {
        Button(action: {
            selectedModel = model
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                dismiss()
            }
        }) {
            HStack(spacing: 12) {
                ModelIconView(model: model, size: 30)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(model.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(textPrimary)

                        if model.isMax {
                            badge("max", color: teal)
                        }
                        if model.isLocal {
                            badge("lokal", color: Color(hex: "34C759"))
                        }
                        if model.mediaKind != nil {
                            badge(model.mediaKind == "video" ? "media" : "bild", color: Color(hex: "7A5AF8"))
                        }
                    }
                    Text(model.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                    Text(priceLine(for: model))
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }

                Spacer()

                if selectedModel.id == model.id {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(teal)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(selectedModel.id == model.id ? Color(hex: "F7F7F4") : Color.white)
        }
        .buttonStyle(.plain)

        if showsThinkingToggle && selectedModel.id == model.id && model.supportsThinking {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tänkande")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(textPrimary)
                    Text("Av som standard · kan öka kostnad och väntetid")
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { storage.settings.isThinkingEnabled(for: model) },
                    set: { storage.setThinkingEnabled($0, for: model) }
                ))
                .labelsHidden()
                .tint(teal)
            }
            .padding(.leading, 58)
            .padding(.trailing, 16)
            .padding(.bottom, 12)
            .background(Color(hex: "F7F7F4"))
        }
    }

    private func priceLine(for model: AIModel) -> String {
        if model.isLocal {
            return "Lokalt på enheten · $0.00"
        }
        if model.mediaKind != nil {
            return model.priceDisplay
        }
        return "\(String(format: "$%.2f", model.inputPricePerMillion)) in / \(String(format: "$%.2f", model.outputPricePerMillion)) ut per 1M tokens"
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color)
            .clipShape(Capsule())
    }
}

#Preview {
    ModelSelectorSheet(selectedModel: .constant(AIModel.defaultModel))
}
