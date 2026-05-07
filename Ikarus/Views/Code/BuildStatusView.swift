import SwiftUI

// MARK: - BuildStatusView
/// Visar byggestatus för ett repo — kompakt banner + expanderad detaljvy.
struct BuildStatusView: View {
    let buildStatus: CodeThread.BuildStatus
    var expanded: Bool = false

    private let teal        = Color(hex: "2A7A7F")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    var body: some View {
        if expanded {
            expandedView
        } else {
            compactBanner
        }
    }

    // MARK: - Kompakt banner (vis i thread-cell)
    private var compactBanner: some View {
        HStack(spacing: 6) {
            statusIcon
                .font(.system(size: 11))
            Text(statusLabel)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(statusColor)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusColor.opacity(0.10))
        .clipShape(Capsule())
    }

    // MARK: - Expanderad vy (vis i CodeView)
    private var expandedView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.12))
                        .frame(width: 36, height: 36)
                    statusIcon
                        .font(.system(size: 16))
                        .foregroundColor(statusColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Text(statusSubtitle)
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                }
                Spacer()
                if case .building = buildStatus {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(teal)
                }
            }

            // Progress bar (vid byggning)
            if case .building(let start) = buildStatus {
                BuildProgressBar(startTime: start)
            }

            // Felinfo (vid misslyckande)
            if case .failure(let count, _) = buildStatus {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "FF3B30"))
                    Text("\(count) fel hittade")
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "FF3B30"))
                    Spacer()
                    Text("Se logg")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(teal)
                }
                .padding(10)
                .background(Color(hex: "FF3B30").opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Computed properties
    private var statusColor: Color {
        switch buildStatus {
        case .idle:              return Color(hex: "8E8E93")
        case .building:         return teal
        case .success:          return Color(hex: "34C759")
        case .failure:          return Color(hex: "FF3B30")
        }
    }

    private var statusIcon: some View {
        Group {
            switch buildStatus {
            case .idle:
                Image(systemName: "circle.dashed")
                    .foregroundColor(statusColor)
            case .building:
                Image(systemName: "hammer.fill")
                    .foregroundColor(statusColor)
            case .success:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(statusColor)
            case .failure:
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(statusColor)
            }
        }
    }

    private var statusLabel: String {
        switch buildStatus {
        case .idle:              return "Inaktiv"
        case .building:         return "Bygger..."
        case .success:          return "Lyckat"
        case .failure(let n, _): return "\(n) fel"
        }
    }

    private var statusTitle: String {
        switch buildStatus {
        case .idle:              return "Redo"
        case .building:         return "Bygger projekt..."
        case .success:          return "Bygget lyckades"
        case .failure:          return "Bygget misslyckades"
        }
    }

    private var statusSubtitle: String {
        switch buildStatus {
        case .idle:              return "Inget aktivt bygge"
        case .building(let t):   return "Startade \(t.formatted(date: .omitted, time: .shortened))"
        case .success(let t):   return "Klart \(t.formatted(date: .omitted, time: .shortened))"
        case .failure(_, let t): return "Misslyckades \(t.formatted(date: .omitted, time: .shortened))"
        }
    }
}

// MARK: - BuildProgressBar
/// Animerad progress bar för byggprocess.
struct BuildProgressBar: View {
    let startTime: Date
    @State private var progress: Double = 0.0
    @State private var timer: Timer?
    private let teal = Color(hex: "2A7A7F")

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: "E8E7E3"))
                RoundedRectangle(cornerRadius: 4)
                    .fill(teal)
                    .frame(width: geo.size.width * progress)
                    .animation(.linear(duration: 0.5), value: progress)
            }
        }
        .frame(height: 6)
        .onAppear { startProgress() }
        .onDisappear {
            timer?.invalidate()
            timer = nil
        }
    }

    private func startProgress() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { timer in
            DispatchQueue.main.async {
                guard progress < 0.9 else {
                    timer.invalidate()
                    self.timer = nil
                    return
                }
            if progress < 0.9 {
                progress += Double.random(in: 0.05...0.15)
                progress = min(progress, 0.9)
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        BuildStatusView(buildStatus: .idle,            expanded: true)
        BuildStatusView(buildStatus: .building(startTime: Date()), expanded: true)
        BuildStatusView(buildStatus: .success(lastBuild: Date()),  expanded: true)
        BuildStatusView(buildStatus: .failure(errorCount: 3, lastBuild: Date()), expanded: true)
    }
    .padding()
    .background(Color(hex: "F9F9F9"))
}
