import SwiftUI

struct ThreadListView: View {
    @StateObject private var storage = StorageService.shared
    var onBack: (() -> Void)? = nil
    var onSettings: (() -> Void)? = nil
    var onNewThread: (() -> Void)? = nil
    var onSelectThread: ((ConversationThread) -> Void)? = nil
    var showsCodeThreads: Bool = false

    @State private var searchText = ""
    @State private var showingDeleteAlert = false
    @State private var showingRenameAlert = false
    @State private var threadToDelete: ConversationThread?
    @State private var threadToRename: ConversationThread?
    @State private var renameTitle = ""
    @State private var selectedThread: ConversationThread?
    @State private var showingChat = false
    @State private var isPressedLeft = false
    @State private var isPressedRight = false

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color.white
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    private var filteredThreads: [ConversationThread] {
        let all = storage.threads
            .filter { $0.isCodeThread == showsCodeThreads }
            .sorted { $0.timestamp > $1.timestamp }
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
                header
                searchBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)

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
        .alert("Ta bort tråd?", isPresented: $showingDeleteAlert) {
            Button("Ta bort", role: .destructive) {
                if let t = threadToDelete {
                    storage.deleteThread(t)
                }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Den här tråden raderas permanent.")
        }
        .alert("Döp om tråd", isPresented: $showingRenameAlert) {
            TextField("Namn", text: $renameTitle)
            Button("Spara") {
                if let threadToRename {
                    storage.renameThread(threadToRename, title: renameTitle)
                }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Ge tråden ett tydligare namn.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                if let onBack { onBack() }
                else { onSettings?() }
            }) {
                Image(systemName: onBack == nil ? "gearshape" : "chevron.left")
                    .font(.system(size: onBack == nil ? 21 : 18, weight: onBack == nil ? .regular : .semibold))
                    .foregroundColor(textPrimary)
                    .frame(width: 36, height: 36)
                    .background(onBack == nil ? Color.clear : Color(hex: "F2F1EE"))
                    .clipShape(Circle())
            }
            .scaleEffect(isPressedLeft ? 0.90 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.65), value: isPressedLeft)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isPressedLeft = true }
                    .onEnded { _ in isPressedLeft = false }
            )

            Spacer()

            Text(showsCodeThreads ? "Code-trådar" : "Chatt-trådar")
                .font(.system(size: 15))
                .foregroundColor(textPrimary)

            Spacer()

            Button(action: {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if let onSettings { onSettings() }
                else if let onNewThread { onNewThread() }
                else {
                    selectedThread = nil
                    showingChat = true
                }
            }) {
                Image(systemName: onSettings == nil ? "square.and.pencil" : "gearshape")
                    .font(.system(size: onSettings == nil ? 20 : 19, weight: .medium))
                    .foregroundColor(textPrimary)
                    .frame(width: 36, height: 36)
                    .background(Color(hex: "F2F1EE"))
                    .clipShape(Circle())
            }
            .scaleEffect(isPressedRight ? 0.90 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.65), value: isPressedRight)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isPressedRight = true }
                    .onEnded { _ in isPressedRight = false }
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
            TextField("Sök trådar", text: $searchText)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(hex: "F2F1EE"))
        .clipShape(Capsule())
    }

    private var threadList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                let grouped = groupedThreads()
                ForEach(grouped, id: \.0) { section, threads in
                    VStack(spacing: 0) {
                        ForEach(threads) { thread in
                            ThreadCell(
                                thread: thread,
                                onRename: {
                                    threadToRename = thread
                                    renameTitle = thread.title
                                    showingRenameAlert = true
                                },
                                onDelete: {
                                    threadToDelete = thread
                                    showingDeleteAlert = true
                                }
                            )
                                .onTapGesture {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    if let onSelectThread { onSelectThread(thread) }
                                    else {
                                        selectedThread = thread
                                        showingChat = true
                                    }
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
                                Color.clear.frame(height: 8)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, section == grouped.first?.0 ? 0 : 12)
                }
            }
            .padding(.bottom, 88)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 44))
                .foregroundColor(Color(hex: "D1D1D6"))
            Text(searchText.isEmpty ? "Inga trådar än" : "Inga resultat")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(textMuted)
            Text(searchText.isEmpty ? (showsCodeThreads ? "Dina code-sessioner sparas här" : "Dina samtal sparas här automatiskt") : "Prova ett annat sökord")
                .font(.system(size: 14))
                .foregroundColor(textFaint)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func groupedThreads() -> [(String, [ConversationThread])] {
        let now = Date()
        let cal = Calendar.current
        var today: [ConversationThread] = []
        var yesterday: [ConversationThread] = []
        var thisWeek: [ConversationThread] = []
        var older: [ConversationThread] = []
        for t in filteredThreads {
            if cal.isDateInToday(t.timestamp) { today.append(t) }
            else if cal.isDateInYesterday(t.timestamp) { yesterday.append(t) }
            else if let weekAgo = cal.date(byAdding: .day, value: -7, to: now), t.timestamp > weekAgo { thisWeek.append(t) }
            else { older.append(t) }
        }
        var result: [(String, [ConversationThread])] = []
        if !today.isEmpty { result.append(("Idag", today)) }
        if !yesterday.isEmpty { result.append(("Igår", yesterday)) }
        if !thisWeek.isEmpty { result.append(("Denna vecka", thisWeek)) }
        if !older.isEmpty { result.append(("Äldre", older)) }
        return result
    }
}

#Preview {
    ThreadListView()
}
