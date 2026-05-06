import SwiftUI

struct ThreadListView: View {
    @StateObject private var storage = StorageService.shared
    @State private var searchText = ""
    @State private var showingDeleteAlert = false
    @State private var threadToDelete: Thread?
    @State private var selectedThread: Thread?
    @State private var showingChat = false

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    private var filteredThreads: [Thread] {
        let all = storage.threads.sorted { $0.timestamp > $1.timestamp }
        if searchText.isEmpty { return all }
        return all.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.preview.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                header

                // Search bar
                searchBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)

                if filteredThreads.isEmpty {
                    emptyState
                } else {
                    threadList
                }
            }
        }
        .sheet(isPresented: $showingChat) {
            if let thread = selectedThread {
                ChatView(existingThread: thread)
            }
        }
        .alert("Ta bort tr\u{00e5}d?", isPresented: $showingDeleteAlert) {
            Button("Ta bort", role: .destructive) {
                if let t = threadToDelete {
                    storage.deleteThread(t)
                }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Den h\u{00e4}r tr\u{00e5}den raderas permanent.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Tr\u{00e5}dar")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(textPrimary)

            Spacer()

            Button(action: {
                selectedThread = nil
                showingChat = true
            }) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 18))
                    .foregroundColor(teal)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
            TextField("S\u00f6k tr\u00e5dar...", text: $searchText)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    // MARK: - Thread List

    private var threadList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                // Group by date
                let grouped = groupedThreads()
                ForEach(grouped, id: \.0) { section, threads in
                    // Section header
                    HStack {
                        Text(section)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(textFaint)
                            .textCase(.uppercase)
                            .tracking(0.5)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 6)

                    // Threads in section
                    VStack(spacing: 0) {
                        ForEach(threads) { thread in
                            ThreadCell(thread: thread)
                                .onTapGesture {
                                    selectedThread = thread
                                    showingChat = true
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        threadToDelete = thread
                                        showingDeleteAlert = true
                                    } label: {
                                        Label("Ta bort", systemImage: "trash")
                                    }
                                }

                            if thread.id != threads.last?.id {
                                Divider()
                                    .padding(.leading, 70)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 32)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 44))
                .foregroundColor(Color(hex: "D1D1D6"))
            Text(searchText.isEmpty ? "Inga tr\u00e5dar \u00e4n" : "Inga resultat")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(textMuted)
            Text(searchText.isEmpty ? "Dina samtal sparas h\u00e4r automatiskt" : "Prova ett annat s\u00f6kord")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Group by date

    private func groupedThreads() -> [(String, [Thread])] {
        let now = Date()
        let cal = Calendar.current

        var today: [Thread] = []
        var yesterday: [Thread] = []
        var thisWeek: [Thread] = []
        var older: [Thread] = []

        for t in filteredThreads {
            if cal.isDateInToday(t.timestamp) {
                today.append(t)
            } else if cal.isDateInYesterday(t.timestamp) {
                yesterday.append(t)
            } else if let weekAgo = cal.date(byAdding: .day, value: -7, to: now),
                      t.timestamp > weekAgo {
                thisWeek.append(t)
            } else {
                older.append(t)
            }
        }

        var result: [(String, [Thread])] = []
        if !today.isEmpty { result.append(("Idag", today)) }
        if !yesterday.isEmpty { result.append(("Ig\u00e5r", yesterday)) }
        if !thisWeek.isEmpty { result.append(("Denna vecka", thisWeek)) }
        if !older.isEmpty { result.append(("\u00c4ldre", older)) }
        return result
    }
}

#Preview {
    ThreadListView()
}
