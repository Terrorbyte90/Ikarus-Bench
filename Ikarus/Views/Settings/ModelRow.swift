import SwiftUI

struct ModelRow: View {
    let title: String
    let subtitle: String
    let currentModelName: String
    let badge: String?
    var badgeColor: Color = Color(hex: "2A7A7F")
    var onTap: (() -> Void)? = nil

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        Button(action: { onTap?() }) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 15))
                            .foregroundColor(textPrimary)
                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(badgeColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(badgeColor.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                }

                Spacer()

                Text(currentModelName)
                    .font(.system(size: 13))
                    .foregroundColor(textMuted)
                    .lineLimit(1)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(textFaint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 0) {
        ModelRow(
            title: "Chattmodell",
            subtitle: "Används för alla konversationer",
            currentModelName: "Qwen 3 1.7B",
            badge: "LOCAL"
        )
        Divider().padding(.leading, 16)
        ModelRow(
            title: "Kodmodell",
            subtitle: "Används i Code-läge",
            currentModelName: "Qwen 3.6 Plus",
            badge: "PRO",
            badgeColor: Color(hex: "7A5AF8")
        )
    }
    .background(Color.white)
    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    .padding()
}
