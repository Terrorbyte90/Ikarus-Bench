import SwiftUI

// MARK: - MemorySettingsView
/// Hanterar Ikarus minnesbank — visa, sök, ta bort enskilda minnen.
struct MemorySettingsView: View {
    @StateObject private var storage    = StorageService.shared
    @Environment(\.dismiss) var dismiss

    private let teal        = Color(hex: "2A7A7F")
    private let bg          = Color(hex: "F9F9F9")
    private let sheetBg     = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    @State private var searchText: String = ""
    @State private var showDeleteAllAlert = false
    @State private var pendingDeleteId: String? = nil

    private var filteredMemories: [AppMemory] {
        let all = storage.settings.memories
        if searchText.isEmpty { return all }
        return all.filter { $0.content.localizedCaseInsensitiveContains(searchText) ||
                            $0.category.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Minnen")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(textPrimary)
                        Text("\(storage.settings.memories.count) sparade minnen")
                            .font(.system(size: 13))
                            .foregroundColor(textMuted)
                    }
                    Spacer()
                    HStack(spacing: 12) {
                        // Delete all
                        if !storage.settings.memories.isEmpty {
                            Button { showDeleteAllAlert = true } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color(hex: "FF3B30"))
                            }
                        }
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(textFaint)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)

                // Minnestoggle
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(hex: "34C759").opacity(0.12))
                            .frame(width: 34, height: 34)
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 15))
                            .foregroundColor(Color(hex: "34C759"))
                    }
                    Text("Aktivera minne")
                        .font(.system(size: 15))
                        .foregroundColor(textPrimary)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { storage.settings.memoryEnabled },
                        set: { storage.updateSetting(\.memoryEnabled, value: $0) }
                    ))
                    .labelsHidden()
                    .tint(teal)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                // Sökfält
                if !storage.settings.memories.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14))
                            .foregroundColor(textFaint)
                        TextField("Sök i minnen...", text: $searchText)
                            .font(.system(size: 15))
                            .foregroundColor(textPrimary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                // Minneslist
                if storage.settings.memories.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "brain")
                            .font(.system(size: 40))
                            .foregroundColor(textFaint)
                        Text("Inga minnen än")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(textPrimary)
                        Text("Ikarus sparar automatiskt viktiga fakta\nfrån dina konversationer.")
                            .font(.system(size: 14))
                            .foregroundColor(textMuted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 40)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            if filteredMemories.isEmpty {
                                Text("Inga minnen matchar \"\(searchText)\"")
                                    .font(.system(size: 14))
                                    .foregroundColor(textMuted)
                                    .padding(.vertical, 32)
                            } else {
                                ForEach(filteredMemories) { memory in
                                    memoryRow(memory)
                                    if memory.id != filteredMemories.last?.id {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                        }
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .alert("Ta bort alla minnen?", isPresented: $showDeleteAllAlert) {
            Button("Ta bort alla", role: .destructive) {
                storage.updateSetting(\.memories, value: [])
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Alla \(storage.settings.memories.count) minnen raderas permanent.")
        }
    }

    // MARK: - Memory Row
    private func memoryRow(_ memory: AppMemory) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Kategori-ikon
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(categoryColor(memory.category).opacity(0.12))
                    .frame(width: 34, height: 34)
                Image(systemName: categoryIcon(memory.category))
                    .font(.system(size: 14))
                    .foregroundColor(categoryColor(memory.category))
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(memory.content)
                    .font(.system(size: 14))
                    .foregroundColor(textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(memory.category.capitalized)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(categoryColor(memory.category))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(categoryColor(memory.category).opacity(0.10))
                        .clipShape(Capsule())

                    Text(memory.createdAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.system(size: 11))
                        .foregroundColor(textFaint)
                }
            }

            Spacer()

            // Delete knapp
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    storage.updateSetting(\.memories, value: storage.settings.memories.filter { $0.id != memory.id })
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(textFaint)
                    .padding(6)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Helpers
    private func categoryIcon(_ category: String) -> String {
        switch category.lowercased() {
        case "yrke", "profession": return "briefcase"
        case "preferens", "preference": return "heart"
        case "projekt", "project": return "folder"
        case "väna", "habit": return "repeat"
        case "åsikt", "opinion": return "bubble.left"
        default: return "brain"
        }
    }

    private func categoryColor(_ category: String) -> Color {
        switch category.lowercased() {
        case "yrke", "profession": return Color(hex: "FF9F0A")
        case "preferens", "preference": return Color(hex: "FF3B30")
        case "projekt", "project": return teal
        case "väna", "habit": return Color(hex: "34C759")
        case "åsikt", "opinion": return Color(hex: "7A5AF8")
        default: return Color(hex: "8E8E93")
        }
    }
}

// MARK: - AppMemory model (om ej definierad i Settings.swift)
// Denna struct är fallback — ta bort om AppMemory redan finns i Settings.swift
struct AppMemory: Identifiable, Codable {
    var id: String = UUID().uuidString
    let content: String
    let category: String
    let createdAt: Date
    let confidence: Double
}

#Preview {
    MemorySettingsView()
}
