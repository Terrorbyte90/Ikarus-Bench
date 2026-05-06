import SwiftUI

struct ThreadCell: View {
    let thread: Thread
    var onDelete: (() -> Void)? = nil

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")
    private let divider = Color.black.opacity(0.07)

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(thread.isCodeThread ? teal.opacity(0.12) : Color(hex: "F2F1EE"))
                    .frame(width: 40, height: 40)
                Image(systemName: thread.isCodeThread ? "chevron.left.forwardslash.chevron.right" : "bubble.left")
                    .font(.system(size: 16))
                    .foregroundColor(thread.isCodeThread ? teal : Color(hex: "8E8E93"))
            }

            // Text
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(thread.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(textPrimary)
                        .lineLimit(1)

                    Spacer()

                    Text(thread.timeAgoDisplay)
                        .font(.system(size: 12))
                        .foregroundColor(textFaint)
                }

                Text(thread.preview)
                    .font(.system(size: 13))
                    .foregroundColor(textMuted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                // Badges
                if thread.isCodeThread || thread.hasDeepResearch || thread.repoName != nil {
                    HStack(spacing: 6) {
                        if thread.isCodeThread {
                            threadBadge("Code", color: teal)
                        }
                        if thread.hasDeepResearch {
                            threadBadge("Deep Research", color: Color(hex: "7A5AF8"))
                        }
                        if let repo = thread.repoName {
                            threadBadge(repo, color: Color(hex: "8E8E93"))
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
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
        ThreadCell(thread: Thread(
            title: "SwiftUI animation med spring",
            preview: "Hur anv\u{00e4}nder man .spring() korrekt i SwiftUI f\u{00f6}r att f\u{00e5} en sm\u{00f6}dig bounce-effekt?",
            isCodeThread: false
        ))
        Divider().padding(.leading, 70)
        ThreadCell(thread: Thread(
            title: "Refaktorera ChatView",
            preview: "Dela upp ChatView i mindre komponenter och l\u{00e4}gg logiken i en ViewModel.",
            isCodeThread: true,
            repoName: "Ikarus"
        ))
    }
    .background(Color.white)
}
