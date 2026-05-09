import SwiftUI

// MARK: - SmartPromptTemplates
struct SmartPromptTemplates: View {
    let templates: [PromptTemplate]
    let onSelect: (String) -> Void

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suggested Prompts")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(textMuted)
                .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(templates.prefix(4), id: \.title) { template in
                        Button {
                            onSelect(template.prompt)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text(template.icon)
                                        .font(.system(size: 14))
                                    Text(template.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .lineLimit(1)
                                }

                                Text(template.category.rawValue)
                                    .font(.system(size: 10))
                                    .foregroundColor(textMuted)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color(hex: "F2F1EE"))
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Preview
#Preview {
    SmartPromptTemplates(
        templates: [
            PromptTemplate(
                title: "Debug Swift Error",
                icon: "🐛",
                prompt: "Analysera detta Swift-fel",
                category: .debug
            ),
            PromptTemplate(
                title: "Write Unit Tests",
                icon: "✅",
                prompt: "Skriv unit tests för",
                category: .test
            )
        ],
        onSelect: { _ in }
    )
}
