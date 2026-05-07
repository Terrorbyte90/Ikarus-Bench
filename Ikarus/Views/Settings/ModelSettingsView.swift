import SwiftUI

// MARK: - ModelSettingsView
/// Fullständig modellväljarvy från Settings → Modeller.
/// Visar alla 18 modeller grupperade efter leverantör.
struct ModelSettingsView: View {
    @StateObject private var storage = StorageService.shared
    @Environment(\.dismiss) var dismiss

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let sheetBg     = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    // Grupper för sektionering
    private let groupOrder: [String] = ["Lokal", "Alibaba", "OpenAI", "Anthropic", "Google", "Deepseek", "Meta", "xAI", "MiniMax", "Moonshot", "Apple"]

    private var grouped: [(String, [AIModel])] {
        let dict = Dictionary(grouping: AIModel.allModels) { model -> String in
            if model.isLocal { return "Lokal" }
            let slug = model.openRouterSlug
            if slug.hasPrefix("anthropic")  { return "Anthropic" }
            if slug.hasPrefix("openai")     { return "OpenAI" }
            if slug.hasPrefix("google")     { return "Google" }
            if slug.hasPrefix("qwen")       { return "Alibaba" }
            if slug.hasPrefix("deepseek")   { return "Deepseek" }
            if slug.hasPrefix("meta")       { return "Meta" }
            if slug.hasPrefix("xai")        { return "xAI" }
            if slug.hasPrefix("minimax")    { return "MiniMax" }
            if slug.hasPrefix("moonshot")   { return "Moonshot" }
            if slug.hasPrefix("apple")      { return "Apple" }
            return "Annat"
        }
        return groupOrder.compactMap { key in
            guard let models = dict[key], !models.isEmpty else { return nil }
            return (key, models)
        }
    }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Modeller")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(textPrimary)
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(textFaint)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)

                    // Default model sektion
                    sectionHeader("Standardmodell för chatt")
                    VStack(spacing: 0) {
                        ForEach(AIModel.allModels) { model in
                            modelSelectionRow(
                                model: model,
                                isSelected: storage.settings.selectedModelId == model.id
                            ) {
                                storage.updateSetting(\.selectedModelId, value: model.id)
                            }
                            if model.id != AIModel.allModels.last?.id {
                                Divider().padding(.leading, 62)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)

                    // Discovery model sektion
                    sectionHeader("Standardmodell för Discovery")
                    VStack(spacing: 0) {
                        ForEach(AIModel.allModels) { model in
                            modelSelectionRow(
                                model: model,
                                isSelected: (storage.settings.discoveryModelId ?? "qwen1.7b") == model.id
                            ) {
                                storage.updateSetting(\.discoveryModelId, value: Optional(model.id))
                            }
                            if model.id != AIModel.allModels.last?.id {
                                Divider().padding(.leading, 62)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)

                    // Code model sektion
                    sectionHeader("Standardmodell för kod")
                    VStack(spacing: 0) {
                        ForEach(AIModel.allModels) { model in
                            modelSelectionRow(
                                model: model,
                                isSelected: storage.settings.codeModelId == model.id
                            ) {
                                storage.updateSetting(\.codeModelId, value: model.id)
                            }
                            if model.id != AIModel.allModels.last?.id {
                                Divider().padding(.leading, 62)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    // MARK: - Row
    private func modelSelectionRow(
        model: AIModel,
        isSelected: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Ikon
                ZStack {
                    Circle()
                        .fill(teal.opacity(0.10))
                        .frame(width: 38, height: 38)
                    Image(systemName: model.isLocal ? "internaldrive" : "sparkle")
                        .font(.system(size: 15))
                        .foregroundColor(teal)
                }

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(model.name)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(textPrimary)
                        if model.isPro {
                            badge("PRO", color: Color(hex: "7A5AF8"))
                        } else if model.isMax {
                            badge("MAX", color: Color(hex: "FF9F0A"))
                        } else if model.isLocal {
                            badge("LOCAL", color: teal)
                        }
                        if model.supportsThinking {
                            Image(systemName: "brain")
                                .font(.system(size: 10))
                                .foregroundColor(textFaint)
                        }
                    }
                    Text(model.priceDisplay)
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                }

                Spacer()

                // Checkmark
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(teal)
                } else {
                    Circle()
                        .stroke(Color(hex: "D1D1D6"), lineWidth: 1.5)
                        .frame(width: 20, height: 20)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(textFaint)
            .textCase(.uppercase)
            .tracking(0.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

#Preview {
    ModelSettingsView()
}
