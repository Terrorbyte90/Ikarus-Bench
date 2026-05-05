import SwiftUI

struct CategoryTabs: View {
    @Binding var selectedCategory: NewsCategory
    let categories: [NewsCategory]

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(categories) { cat in
                    let isSelected = cat.id == selectedCategory.id
                    Button(action: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            selectedCategory = cat
                        }
                    }) {
                        Text(cat.name)
                            .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                            .foregroundColor(isSelected ? .white : textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(isSelected ? teal : Color(hex: "F2F1EE"))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
    }
}

#Preview {
    CategoryTabs(
        selectedCategory: .constant(NewsCategory.allCategories[0]),
        categories: NewsCategory.allCategories
    )
    .background(Color(hex: "F9F9F9"))
}
