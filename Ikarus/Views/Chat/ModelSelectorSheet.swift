import SwiftUI

struct ModelSelectorSheet: View {
    @Binding var selectedModel: AIModel
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""

    private let teal = Color(hex: "2A7A7F")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let divider = Color.black.opacity(0.07)

    private var filteredModels: [AIModel] {
        if searchText.isEmpty { return AIModel.allModels }
        return AIModel.allModels.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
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

                // Title + close
                HStack {
                    Text("Välj modell")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)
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
                .padding(.horizontal, 20)
                .padding(.bottom, 14)

                // Search
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14))
                        .foregroundColor(textFaint)
                    TextField("Sök modell...", text: $searchText)
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                // Model list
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
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                // Icon circle
                ZStack {
                    Circle()
                        .fill(model.isLocal ? teal.opacity(0.12) : Color(hex: "F2F1EE"))
                        .frame(width: 40, height: 40)
                    Image(systemName: model.iconName)
                        .font(.system(size: 17))
                        .foregroundColor(model.isLocal ? teal : textPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(model.name)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(textPrimary)

                        if model.isPro {
                            badge("PRO", color: teal)
                        }
                        if model.isMax {
                            badge("MAX", color: Color(hex: "FF3B30"))
                        }
                        if model.isLocal {
                            badge("LOCAL", color: Color(hex: "34C759"))
                        }
                    }
                    Text(model.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                }

                Spacer()

                if model.isLocal {
                    Text("Gratis")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "34C759"))
                } else {
                    Text(model.priceDisplay)
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                        .multilineTextAlignment(.trailing)
                }

                if selectedModel.id == model.id {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(teal)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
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
