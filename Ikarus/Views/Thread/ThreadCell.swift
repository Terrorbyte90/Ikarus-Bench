import SwiftUI

struct ThreadCell: View {
    let thread: ConversationThread
    var onRename: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let divider = Color.black.opacity(0.07)

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(thread.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(textPrimary)
                    .lineLimit(2)
                    .lineSpacing(2)

                Text(thread.preview)
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "555555"))
                    .lineLimit(2)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 14) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 12))
                        Text(thread.timeAgoDisplay)
                            .font(.system(size: 13))
                    }
                    .foregroundColor(textMuted)

                    if thread.hasDeepResearch {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11))
                            Text("Djupgående Forskning")
                                .font(.system(size: 12))
                        }
                        .foregroundColor(teal)
                    }
                }
                .padding(.top, 3)
            }

            Spacer(minLength: 8)

            Menu {
                Button {
                    onRename?()
                } label: {
                    Label("Döp om", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    onDelete?()
                } label: {
                    Label("Ta bort", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(textMuted)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .offset(y: -4)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 8)
        .background(Color.white)
        .contentShape(Rectangle())
    }

    private func threadBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.1))
            .clipShape(Capsule())
    }
}

#Preview {
    VStack(spacing: 0) {
        ThreadCell(thread: ConversationThread(
            title: "SwiftUI animation med spring",
            preview: "Hur använder man .spring() korrekt i SwiftUI för att få en smidig bounce-effekt?",
            isCodeThread: false
        ))
        Divider().padding(.leading, 70)
        ThreadCell(thread: ConversationThread(
            title: "Refaktorera ChatView",
            preview: "Dela upp ChatView i mindre komponenter och lägg logiken i en ViewModel.",
            isCodeThread: true,
            repoName: "Ikarus"
        ))
    }
    .background(Color.white)
}
