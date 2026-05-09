import SwiftUI

// MARK: - MemoryManagementView
struct MemoryManagementView: View {
    @State private var appMemoryUsage: Double = 0
    @State private var updateTimer: Timer?

    private let teal = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let warningColor = Color(hex: "FF3B30")

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "memorychip")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(teal)

                Text("Memory Management")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(textPrimary)

                Spacer()

                Text("\(Int(appMemoryUsage)) MB")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(memoryStatusColor)
            }

            // Memory gauge
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("App Memory Usage")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(textMuted)

                    Spacer()

                    Text(memoryStatus)
                        .font(.system(size: 10))
                        .foregroundColor(memoryStatusColor)
                }

                ProgressView(value: appMemoryUsage / 500.0)
                    .tint(memoryStatusColor)
                    .frame(height: 8)

                HStack {
                    Text("Estimated limit: 500 MB")
                        .font(.system(size: 10))
                        .foregroundColor(textMuted)

                    Spacer()

                    if appMemoryUsage > 400 {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(warningColor)

                            Text("Close unused chats")
                                .font(.system(size: 10))
                                .foregroundColor(warningColor)
                        }
                    }
                }
            }

            // LLM Context window usage
            VStack(alignment: .leading, spacing: 8) {
                Text("LLM Context Window")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(textMuted)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Current prompt tokens:")
                                .font(.system(size: 10))
                                .foregroundColor(textMuted)

                            Spacer()

                            Text("~1,250 / 128,000")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(textPrimary)
                        }

                        ProgressView(value: 1250.0 / 128000.0)
                            .tint(teal)
                    }
                }
            }

            // Performance recommendations
            VStack(alignment: .leading, spacing: 8) {
                Text("Recommendations")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(textMuted)

                recommendationItem(
                    icon: "checkmark.circle.fill",
                    text: "Memory usage is normal",
                    color: Color(hex: "34C759")
                )

                recommendationItem(
                    icon: "info.circle.fill",
                    text: "Using \(Int(appMemoryUsage))% of app memory",
                    color: teal
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: "E8E7E3"), lineWidth: 1)
        )
        .onAppear {
            updateMemoryUsage()
            updateTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
                updateMemoryUsage()
            }
        }
        .onDisappear {
            updateTimer?.invalidate()
        }
    }

    private var memoryStatus: String {
        if appMemoryUsage > 400 {
            return "⚠️ High"
        } else if appMemoryUsage > 300 {
            return "🟡 Moderate"
        } else {
            return "✅ Good"
        }
    }

    private var memoryStatusColor: Color {
        if appMemoryUsage > 400 {
            return warningColor
        } else if appMemoryUsage > 300 {
            return Color(hex: "FF9500")
        } else {
            return Color(hex: "34C759")
        }
    }

    private func recommendationItem(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(color)

            Text(text)
                .font(.system(size: 10))
                .foregroundColor(textPrimary)

            Spacer()
        }
    }

    private func updateMemoryUsage() {
        // Simulate memory usage - in real app would use MemoryWarning notifications
        let randomVariation = Double.random(in: -5...5)
        appMemoryUsage = max(50, min(500, appMemoryUsage + randomVariation))
    }
}

// MARK: - Preview
#Preview {
    MemoryManagementView()
        .padding()
        .background(Color(hex: "F9F9F9"))
}
