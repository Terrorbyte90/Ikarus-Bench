import SwiftUI

struct FilterSheet: View {
    @Environment(\.dismiss) var dismiss
    @Binding var selectedCategories: Set<String>
    @Binding var sortByRecent: Bool

    private let teal = Color(hex: "2A7A7F")
    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Handle
                HStack {
                    Spacer()
                    Capsule()
                        .fill(Color(hex: "D1D1D6"))
                        .frame(width: 36, height: 4)
                    Spacer()
                }
                .padding(.top, 10)
                .padding(.bottom, 18)

                // Title row
                HStack {
                    Text("Filter")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Spacer()
                    Button("Rensa") {
                        selectedCategories.removeAll()
                        sortByRecent = true
                    }
                    .font(.system(size: 14))
                    .foregroundColor(teal)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)

                // Sort section
                sectionHeader("Sortering")

                VStack(spacing: 0) {
                    filterToggleRow(
                        title: "Senaste först",
                        icon: "clock",
                        isOn: sortByRecent
                    ) { sortByRecent = true }

                    Divider().padding(.leading, 44)

                    filterToggleRow(
                        title: "Populärast",
                        icon: "flame",
                        isOn: !sortByRecent
                    ) { sortByRecent = false }
                }
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // Categories section
                sectionHeader("Kategorier")

                VStack(spacing: 0) {
                    ForEach(Array(NewsCategory.allCategories.enumerated()), id: \.element.id) { idx, cat in
                        categoryRow(cat)
                        if idx < NewsCategory.allCategories.count - 1 {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 16)

                Spacer()

                // Apply button
                Button(action: { dismiss() }) {
                    Text("Visa nyheter")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(teal)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(textFaint)
            .textCase(.uppercase)
            .tracking(0.5)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
    }

    private func filterToggleRow(title: String, icon: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundColor(textMuted)
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 15))
                    .foregroundColor(textPrimary)
                Spacer()
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(teal)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }

    private func categoryRow(_ cat: NewsCategory) -> some View {
        Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                if selectedCategories.contains(cat.id) {
                    selectedCategories.remove(cat.id)
                } else {
                    selectedCategories.insert(cat.id)
                }
            }
        }) {
            HStack(spacing: 12) {
                Image(systemName: categoryIcon(cat.id))
                    .font(.system(size: 15))
                    .foregroundColor(textMuted)
                    .frame(width: 20)
                Text(cat.name)
                    .font(.system(size: 15))
                    .foregroundColor(textPrimary)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(selectedCategories.contains(cat.id) ? teal : Color(hex: "D1D1D6"), lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                    if selectedCategories.contains(cat.id) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(teal)
                            .frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }

    private func categoryIcon(_ id: String) -> String {
        switch id {
        case "for-you": return "sparkles"
        case "top-news": return "newspaper"
        case "tech-science": return "cpu"
        case "business": return "chart.line.uptrend.xyaxis"
        case "lifestyle": return "heart"
        case "entertainment": return "film"
        case "arts-culture": return "paintbrush"
        case "sports": return "figure.run"
        default: return "tag"
        }
    }
}

#Preview {
    FilterSheet(
        selectedCategories: .constant(["tech-science"]),
        sortByRecent: .constant(true)
    )
}
