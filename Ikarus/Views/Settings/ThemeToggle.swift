import SwiftUI

struct ThemeToggle: View {
    @Binding var theme: AppSettings.AppTheme

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    private let options: [(AppSettings.AppTheme, String, String)] = [
        (.light, "Ljust", "sun.max"),
        (.system, "Auto", "circle.lefthalf.filled"),
        (.dark, "Mörkt", "moon")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0.rawValue) { option, label, icon in
                let isSelected = theme == option
                Button(action: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        theme = option
                    }
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: icon)
                            .font(.system(size: 14))
                        Text(label)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(isSelected ? teal : textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isSelected ? teal.opacity(0.1) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color(hex: "F2F1EE"))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
}

#Preview {
    ThemeToggle(theme: .constant(.system))
        .padding()
        .background(Color.white)
}
