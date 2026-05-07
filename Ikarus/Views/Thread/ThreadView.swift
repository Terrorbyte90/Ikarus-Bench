import SwiftUI

struct ThreadView: View {
    @StateObject private var storageService = StorageService.shared
    @State private var searchText = ""
    @State private var selectedThread: ConversationThread?
    @State private var showThreadDetail = false
    
    var filteredThreads: [ConversationThread] {
        if searchText.isEmpty {
            return storageService.threads
        }
        return storageService.threads.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.preview.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search bar
                searchSection
                
                // Threads list
                if filteredThreads.isEmpty {
                    emptyState
                } else {
                    threadsList
                }
            }
            .background(Theme.background)
            .navigationTitle("Trådar")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    // MARK: - Search Section
    
    private var searchSection: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Theme.textMuted)
            
            TextField("Sök trådar...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 15))
            
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.textMuted)
                }
            }
        }
        .padding(10)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, Theme.sideMargin)
        .padding(.vertical, 8)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundColor(Theme.textMuted)
            
            Text("Inga trådar ännu")
                .font(.title3)
                .fontWeight(.semibold)
            
            Text("Dina konversationer visas här")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Threads List
    
    private var threadsList: some View {
        List {
            ForEach(filteredThreads) { thread in
                threadRow(thread)
            }
            .onDelete(perform: deleteThreads)
        }
        .listStyle(.plain)
    }
    
    private func threadRow(_ thread: ConversationThread) -> some View {
        Button(action: {
            selectedThread = thread
            showThreadDetail = true
        }) {
            HStack(spacing: 12) {
                // Thread icon
                ZStack {
                    Circle()
                        .fill(thread.isCodeThread ? Theme.primary.opacity(0.15) : Theme.chipBackground)
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: thread.isCodeThread ? "chevron.left.forwardslash.chevron.right" : "bubble.left")
                        .font(.system(size: 16))
                        .foregroundColor(thread.isCodeThread ? Theme.primary : Theme.textMuted)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(thread.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Theme.textPrimary)
                        .lineLimit(1)
                    
                    Text(thread.preview)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textMuted)
                        .lineLimit(1)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(thread.timeAgoDisplay)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textMuted)
                    
                    if thread.isCodeThread {
                        Label(thread.repoName ?? "", systemImage: "server.rack")
                            .font(.system(size: 10))
                            .foregroundColor(Theme.primary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
    
    private func deleteThreads(at offsets: IndexSet) {
        for index in offsets {
            let thread = filteredThreads[index]
            storageService.deleteThread(thread)
        }
    }
}

#Preview {
    ThreadView()
}
