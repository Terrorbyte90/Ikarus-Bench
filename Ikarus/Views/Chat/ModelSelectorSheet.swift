import SwiftUI

struct ModelSelectorSheet: View {
    @Binding var selectedModel: AIModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section("Modeller") {
                    ForEach(AIModel.allModels) { model in
                        modelRow(model)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Välj modell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Klar") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func modelRow(_ model: AIModel) -> some View {
        Button(action: {
            selectedModel = model
            dismiss()
        }) {
            HStack(spacing: 12) {
                // Model icon
                ZStack {
                    Circle()
                        .fill(model.isLocal ? Theme.successBackground : Theme.chipBackground)
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: model.iconName)
                        .font(.system(size: 18))
                        .foregroundColor(model.isLocal ? Theme.success : Theme.primary)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(model.name)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(Theme.textPrimary)
                        
                        if model.isPro {
                            Text("PRO")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Theme.primary)
                                .clipShape(Capsule())
                        }
                        
                        if model.isMax {
                            Text("MAX")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Theme.error)
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text(model.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textMuted)
                }
                
                Spacer()
                
                // Price
                Text(model.priceDisplay)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textMuted)
                    .multilineTextAlignment(.trailing)
                
                // Checkmark if selected
                if selectedModel.id == model.id {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Theme.primary)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

#Preview {
    ModelSelectorSheet(selectedModel: .constant(AIModel.defaultModel))
}
