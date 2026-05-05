import SwiftUI

// MARK: - CostTrackingView
/// Visar detaljerad kostnadsspårning per modell och per månad.
struct CostTrackingView: View {
    @StateObject private var storage    = StorageService.shared
    @StateObject private var costTracker = CostTrackerService.shared
    @Environment(\.dismiss) var dismiss

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    @State private var selectedTab: CostTab = .monthly

    enum CostTab: String, CaseIterable {
        case monthly  = "Per månad"
        case models   = "Per modell"
        case all      = "Total"
    }

    private var currentMonthKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
    }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Kostnader")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(textPrimary)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(textFaint)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

                // Total KPI
                kpiCard
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)

                // Tab picker
                Picker("", selection: $selectedTab) {
                    ForEach(CostTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // Content
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        switch selectedTab {
                        case .monthly:  monthlySection
                        case .models:   modelsSection
                        case .all:      allTimeSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    // MARK: - KPI
    private var kpiCard: some View {
        HStack(spacing: 0) {
            kpiCell(
                title: "Totalt",
                value: String(format: "$%.4f", storage.settings.totalCost),
                icon: "dollarsign.circle.fill",
                color: teal
            )
            Divider().frame(height: 50)
            kpiCell(
                title: "Denna månad",
                value: String(format: "$%.4f", storage.settings.monthlyCosts[currentMonthKey] ?? 0),
                icon: "calendar.circle.fill",
                color: Color(hex: "34C759")
            )
            Divider().frame(height: 50)
            kpiCell(
                title: "Sessioner",
                value: "\(storage.settings.totalMessages)",
                icon: "bubble.left.fill",
                color: Color(hex: "FF9F0A")
            )
        }
        .padding(.vertical, 16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func kpiCell(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hex: "1A1A1A"))
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "8E8E93"))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Monthly
    private var monthlySection: some View {
        VStack(spacing: 0) {
            if storage.settings.monthlyCosts.isEmpty {
                emptyState("Ingen kostnadshistorik", icon: "calendar.badge.clock")
            } else {
                let sorted = storage.settings.monthlyCosts.sorted { $0.key > $1.key }
                ForEach(sorted, id: \.key) { key, cost in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(formattedMonth(key))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(Color(hex: "1A1A1A"))
                            Text(key)
                                .font(.system(size: 12))
                                .foregroundColor(Color(hex: "8E8E93"))
                        }
                        Spacer()
                        Text(String(format: "$%.4f", cost))
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundColor(teal)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(Color.white)

                    if key != sorted.last?.key {
                        Divider().padding(.leading, 16)
                    }
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Per Model
    private var modelsSection: some View {
        VStack(spacing: 0) {
            if storage.settings.costPerModel.isEmpty {
                emptyState("Inga modellkostnader än", icon: "sparkle")
            } else {
                let sorted = storage.settings.costPerModel.sorted { $0.value > $1.value }
                ForEach(sorted, id: \.key) { slug, cost in
                    let modelName = AIModel.allModels.first(where: { $0.openRouterSlug == slug })?.name ?? slug
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(modelName)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(Color(hex: "1A1A1A"))
                            Text(slug)
                                .font(.system(size: 11))
                                .foregroundColor(Color(hex: "BCBCBE"))
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(String(format: "$%.4f", cost))
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundColor(teal)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(Color.white)

                    if slug != sorted.last?.key {
                        Divider().padding(.leading, 16)
                    }
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - All Time
    private var allTimeSection: some View {
        VStack(spacing: 12) {
            costStatRow(label: "Totala meddelanden", value: "\(storage.settings.totalMessages)")
            costStatRow(label: "Total kostnad",      value: String(format: "$%.6f", storage.settings.totalCost))
            costStatRow(label: "Snitt per meddelande", value: {
                let avg = storage.settings.totalMessages > 0
                    ? storage.settings.totalCost / Double(storage.settings.totalMessages) : 0.0
                return String(format: "$%.6f", avg)
            }())
        }
    }

    private func costStatRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(Color(hex: "1A1A1A"))
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundColor(teal)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Helpers
    private func formattedMonth(_ key: String) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        guard let date = f.date(from: key) else { return key }
        f.dateFormat = "MMMM yyyy"
        f.locale = Locale(identifier: "sv_SE")
        return f.string(from: date).capitalized
    }

    private func emptyState(_ message: String, icon: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(Color(hex: "BCBCBE"))
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "8E8E93"))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

#Preview {
    CostTrackingView()
}
