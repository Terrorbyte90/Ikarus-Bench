import SwiftUI

// MARK: - GitHubSetupSheet
/// Premium bottom-sheet för att ansluta och hantera GitHub-repos i Ikarus Code.
struct GitHubSetupSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject private var storage = StorageService.shared
    @ObservedObject private var github = GitHubService.shared

    // Search
    @State private var repoQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchResults: [GitHubRepo] = []

    // Repos
    @State private var connectedRepos: [GitHubRepo] = []

    // Branch picker
    @State private var branchPickerRepo: GitHubRepo?
    @State private var branchOptions: [String] = []
    @State private var showBranchPicker = false

    // Feedback
    @State private var errorMessage: String? = nil
    @State private var statusMessage: String? = nil
    @State private var errorDismissTask: Task<Void, Never>? = nil
    @State private var statusDismissTask: Task<Void, Never>? = nil

    // New project
    @State private var newRepoName: String = ""
    @State private var newRepoPrivate: Bool = true
    @State private var isRepoActionRunning: Bool = false

    // Loading
    @State private var isLoading: Bool = true

    // Design tokens
    private let teal        = Color(hex: "2A7A7F")
    private let sheetBg     = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")
    private let cardBg      = Color.white
    private let errorRed    = Color(hex: "FF3B30")

    // MARK: - Body
    var body: some View {
        ZStack(alignment: .top) {
            sheetBg.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .zIndex(1)

                if isLoading {
                    loadingView
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                } else {
                    scrollContent
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
        }
        .animation(Theme.defaultAnimation, value: isLoading)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
        .task {
            await initialLoad()
        }
        .confirmationDialog(
            branchPickerRepo?.fullName ?? "Välj branch",
            isPresented: $showBranchPicker,
            titleVisibility: .visible
        ) {
            ForEach(branchOptions, id: \.self) { branch in
                Button(branch) {
                    guard var repo = branchPickerRepo else { return }
                    repo.selectedBranch = branch
                    github.selectRepo(repo, branch: branch)
                    updateConnectedRepo(repo)
                }
            }
            Button("Avbryt", role: .cancel) {}
        }
    }

    // MARK: - Header
    private var headerBar: some View {
        VStack(spacing: 0) {
            // Drag indicator
            Capsule()
                .fill(Color(hex: "D1D1D6"))
                .frame(width: 36, height: 4)
                .padding(.top, 10)
                .padding(.bottom, 14)

            HStack(alignment: .center, spacing: 12) {
                // Teal icon badge
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(teal)
                        .frame(width: 36, height: 36)
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("GitHub")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Text("Hantera dina repos och branches")
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "E5E5EA"))
                            .frame(width: 30, height: 30)
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(textMuted)
                    }
                }
                .accessibilityLabel("Stäng")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)

            Divider()
                .overlay(Color(hex: "E5E5EA"))
        }
        .background(sheetBg)
    }

    // MARK: - Loading
    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: teal))
                .scaleEffect(1.1)
            Text("Hämtar repos...")
                .font(.system(size: 14))
                .foregroundColor(textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Scroll Content
    private var scrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {

                // Error / status banner
                if let error = errorMessage {
                    errorBanner(message: error, isError: true)
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else if let status = statusMessage {
                    errorBanner(message: status, isError: false)
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Search bar — always visible
                searchField
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 4)

                // Active repo card
                if let active = github.currentRepo {
                    sectionHeader("Aktivt repo")
                    activeRepoCard(active)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)
                }

                // Search results replace the main list when searching
                if !searchResults.isEmpty {
                    sectionHeader("Sökresultat")
                    repoList(searchResults, isSearchResult: true)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                } else if !connectedRepos.isEmpty {
                    sectionHeader("Dina repos")
                    repoList(connectedRepos, isSearchResult: false)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                } else if !isSearching {
                    emptyState
                }

                // New project section
                sectionHeader("Nytt projekt")
                newProjectCard
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
            }
        }
        .animation(Theme.defaultAnimation, value: errorMessage)
        .animation(Theme.defaultAnimation, value: statusMessage)
        .animation(Theme.defaultAnimation, value: searchResults.count)
    }

    // MARK: - Error / Status Banner
    private func errorBanner(message: String, isError: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isError ? errorRed : teal)

            Text(message)
                .font(.system(size: 13))
                .foregroundColor(isError ? errorRed : teal)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()

            Button {
                withAnimation(Theme.defaultAnimation) {
                    if isError { errorMessage = nil } else { statusMessage = nil }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(isError ? errorRed.opacity(0.6) : teal.opacity(0.6))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isError ? errorRed.opacity(0.08) : teal.opacity(0.08))
        )
    }

    // MARK: - Search Field
    private var searchField: some View {
        HStack(spacing: 10) {
            if isSearching {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: teal))
                    .scaleEffect(0.75)
                    .frame(width: 16, height: 16)
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textFaint)
            }

            TextField("Sök repos...", text: $repoQuery)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit { performSearch() }
                .accessibilityLabel("Sök efter repo")

            if !repoQuery.isEmpty {
                Button {
                    repoQuery = ""
                    searchResults = []
                    isSearching = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(textFaint)
                }
                .accessibilityLabel("Rensa sökning")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    // MARK: - Active Repo Card
    private func activeRepoCard(_ repo: GitHubRepo) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                // Left accent + icon
                ZStack {
                    Circle()
                        .fill(teal.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(teal)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(repo.fullName)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(textPrimary)
                        .lineLimit(1)

                    // Branch row — tappable
                    Button {
                        loadBranches(for: repo)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.branch")
                                .font(.system(size: 10))
                            Text(repo.selectedBranch ?? repo.defaultBranch)
                                .font(.system(size: 12))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundColor(teal)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(teal.opacity(0.10))
                        .clipShape(Capsule())
                    }
                    .accessibilityLabel("Byt branch. Nuvarande: \(repo.selectedBranch ?? repo.defaultBranch)")
                    .accessibilityHint("Tryck för att se alla branches")
                }

                Spacer()

                // Active pill
                Text("Aktiv")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(teal)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(teal.opacity(0.12))
                    .clipShape(Capsule())
            }
            .padding(16)

            Divider()
                .padding(.horizontal, 16)
                .overlay(Color(hex: "E8E8EC"))

            // Disconnect button
            Button {
                withAnimation(Theme.springAnimation) {
                    // Nil out both published properties and clear persisted selection
                    github.deselectRepo()
                }
            } label: {
                Text("Koppla bort")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(errorRed)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .accessibilityLabel("Koppla bort repo \(repo.fullName)")
        }
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            // Left accent border
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.clear)
        )
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(teal)
                .frame(width: 3)
                .padding(.vertical, 12)
                .padding(.leading, 0)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
        }
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
        .clipped()
    }

    // MARK: - Repo List
    private func repoList(_ repos: [GitHubRepo], isSearchResult: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(repos) { repo in
                repoRow(repo, isSearchResult: isSearchResult)
                if repo.id != repos.last?.id {
                    Divider()
                        .padding(.leading, 66)
                        .overlay(Color(hex: "F0F0F4"))
                }
            }
        }
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    private func repoRow(_ repo: GitHubRepo, isSearchResult: Bool) -> some View {
        let isActive = github.currentRepo?.id == repo.id

        return HStack(spacing: 12) {
            // Repo icon
            ZStack {
                Circle()
                    .fill(teal.opacity(0.10))
                    .frame(width: 38, height: 38)
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(teal)
            }

            // Repo info
            VStack(alignment: .leading, spacing: 3) {
                Text(repo.fullName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textPrimary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Image(systemName: "arrow.branch")
                        .font(.system(size: 9))
                    Text(repo.selectedBranch ?? repo.defaultBranch)
                        .font(.system(size: 11))
                    if !isSearchResult && !isActive {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8, weight: .bold))
                    }
                }
                .foregroundColor(isActive ? teal.opacity(0.8) : textFaint)
                .contentShape(Rectangle())
                .onTapGesture {
                    if !isSearchResult {
                        loadBranches(for: repo)
                    }
                }
            }

            Spacer()

            // Action button or active pill
            if isActive {
                Text("Aktiv")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(teal)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(teal.opacity(0.10))
                    .clipShape(Capsule())
            } else {
                Button {
                    connectRepo(repo)
                } label: {
                    Text("Välj")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(teal)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Välj repo \(repo.fullName)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    // MARK: - New Project Card
    private var newProjectCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Repo name field
            VStack(alignment: .leading, spacing: 6) {
                Text("Repo-namn")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(textFaint)
                    .textCase(.uppercase)
                    .tracking(0.5)

                TextField("mitt-nya-projekt", text: $newRepoName)
                    .font(.system(size: 15))
                    .foregroundColor(textPrimary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(hex: "F6F5F2"))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityLabel("Repo-namn")
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            // Privacy toggle
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Privat repo")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(textPrimary)
                    Text("Bara du kan se det")
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                }

                Spacer()

                Toggle("", isOn: $newRepoPrivate)
                    .tint(teal)
                    .accessibilityLabel("Privat repo")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 2)

            Divider()
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .overlay(Color(hex: "F0F0F4"))

            // Action buttons
            HStack(spacing: 10) {
                // Create repo button
                Button {
                    createRepo()
                } label: {
                    HStack(spacing: 7) {
                        if isRepoActionRunning {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.75)
                                .frame(width: 14, height: 14)
                            Text("Skapar...")
                                .font(.system(size: 13, weight: .semibold))
                        } else {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 13))
                            Text("Skapa repo")
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(
                        createIsDisabled
                            ? teal.opacity(0.35)
                            : teal
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .disabled(createIsDisabled)
                .accessibilityLabel("Skapa nytt repo med namnet \(newRepoName)")
                .accessibilityHint(createIsDisabled ? "Ange ett repo-namn först" : "")

                // Clone active button
                Button {
                    duplicateRepo()
                } label: {
                    HStack(spacing: 7) {
                        if isRepoActionRunning {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: teal))
                                .scaleEffect(0.75)
                                .frame(width: 14, height: 14)
                            Text("Klonar...")
                                .font(.system(size: 13, weight: .semibold))
                        } else {
                            Image(systemName: "square.on.square")
                                .font(.system(size: 13))
                            Text("Klona valt")
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .foregroundColor(cloneIsDisabled ? textFaint : teal)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(
                        cloneIsDisabled
                            ? Color(hex: "F0F0F4")
                            : teal.opacity(0.10)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .disabled(cloneIsDisabled)
                .accessibilityLabel("Klona aktivt repo till \(newRepoName)")
                .accessibilityHint(cloneIsDisabled ? "Välj ett repo och ange ett namn först" : "")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(teal.opacity(0.08))
                    .frame(width: 64, height: 64)
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 26, weight: .light))
                    .foregroundColor(teal.opacity(0.5))
            }

            VStack(spacing: 6) {
                Text("Inga repos hittade")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(textPrimary)
                Text("Sök efter ett repo ovan eller skapa ett nytt projekt nedan.")
                    .font(.system(size: 13))
                    .foregroundColor(textMuted)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
        .padding(.bottom, 8)
        .padding(.horizontal, 40)
    }

    // MARK: - Section Header
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(textFaint)
            .textCase(.uppercase)
            .tracking(0.8)
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Computed Helpers
    private var createIsDisabled: Bool {
        isRepoActionRunning || newRepoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var cloneIsDisabled: Bool {
        isRepoActionRunning || github.currentRepo == nil || newRepoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Timeout Helper
    private func withTimeout<T>(_ seconds: Double, operation: @escaping () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw URLError(.timedOut)
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    // MARK: - Async Operations
    private func initialLoad() async {
        isLoading = true
        do {
            try await withTimeout(15) { [self] in
                try await github.validateToken()
            }
            let repos = try await withTimeout(15) { [self] in
                try await github.fetchRepos()
            }
            await MainActor.run {
                connectedRepos = repos
                isLoading = false
            }
        } catch {
            await MainActor.run {
                showError(friendlyMessage(for: error))
                isLoading = false
            }
        }
    }

    private func performSearch() {
        guard !repoQuery.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        guard !isSearching else { return }
        isSearching = true
        errorMessage = nil
        statusMessage = nil

        Task {
            do {
                let results = try await withTimeout(12) { [self] in
                    try await github.searchRepos(query: repoQuery)
                }
                await MainActor.run {
                    searchResults = results
                    isSearching = false
                }
            } catch {
                await MainActor.run {
                    showError(friendlyMessage(for: error))
                    searchResults = []
                    isSearching = false
                }
            }
        }
    }

    private func connectRepo(_ repo: GitHubRepo) {
        Task {
            do {
                let branches = try await withTimeout(10) { [self] in
                    try await github.fetchBranches(for: repo)
                }
                await MainActor.run {
                    var updated = repo
                    updated.selectedBranch = repo.selectedBranch
                        ?? branches.first(where: { $0 == repo.defaultBranch })
                        ?? branches.first
                        ?? repo.defaultBranch
                    github.selectRepo(updated, branch: updated.selectedBranch)
                    updateConnectedRepo(updated)
                    searchResults.removeAll { $0.id == repo.id }
                    showStatus("Ansluten till \(updated.fullName) (\(updated.selectedBranch ?? updated.defaultBranch))")
                }
            } catch {
                await MainActor.run {
                    showError(friendlyMessage(for: error))
                }
            }
        }
    }

    private func loadBranches(for repo: GitHubRepo) {
        Task {
            do {
                let branches = try await withTimeout(10) { [self] in
                    try await github.fetchBranches(for: repo)
                }
                await MainActor.run {
                    branchPickerRepo = repo
                    branchOptions = branches
                    showBranchPicker = true
                }
            } catch {
                await MainActor.run {
                    showError(friendlyMessage(for: error))
                }
            }
        }
    }

    private func createRepo() {
        isRepoActionRunning = true
        errorMessage = nil
        statusMessage = nil

        Task {
            do {
                let repo = try await withTimeout(20) { [self] in
                    try await github.createRepo(name: newRepoName, isPrivate: newRepoPrivate)
                }
                await MainActor.run {
                    updateConnectedRepo(repo)
                    newRepoName = ""
                    isRepoActionRunning = false
                    showStatus("Repo \(repo.fullName) skapades och valdes.")
                }
            } catch {
                await MainActor.run {
                    showError(friendlyMessage(for: error))
                    isRepoActionRunning = false
                }
            }
        }
    }

    private func duplicateRepo() {
        isRepoActionRunning = true
        errorMessage = nil
        statusMessage = nil

        Task {
            do {
                let repo = try await withTimeout(60) { [self] in
                    try await github.duplicateSelectedRepo(to: newRepoName, isPrivate: newRepoPrivate)
                }
                await MainActor.run {
                    updateConnectedRepo(repo)
                    newRepoName = ""
                    isRepoActionRunning = false
                    showStatus("Klonade till \(repo.fullName) (\(repo.selectedBranch ?? repo.defaultBranch)).")
                }
            } catch {
                await MainActor.run {
                    showError(friendlyMessage(for: error))
                    isRepoActionRunning = false
                }
            }
        }
    }

    // MARK: - State Helpers
    private func updateConnectedRepo(_ repo: GitHubRepo) {
        if let index = connectedRepos.firstIndex(where: { $0.id == repo.id }) {
            connectedRepos[index] = repo
        } else {
            connectedRepos.insert(repo, at: 0)
        }
    }

    private func showError(_ message: String) {
        errorDismissTask?.cancel()
        withAnimation(Theme.defaultAnimation) {
            statusMessage = nil
            errorMessage = message
        }
        errorDismissTask = Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            await MainActor.run {
                withAnimation(Theme.defaultAnimation) { errorMessage = nil }
            }
        }
    }

    private func showStatus(_ message: String) {
        statusDismissTask?.cancel()
        withAnimation(Theme.defaultAnimation) {
            errorMessage = nil
            statusMessage = message
        }
        statusDismissTask = Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            await MainActor.run {
                withAnimation(Theme.defaultAnimation) { statusMessage = nil }
            }
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        if let urlError = error as? URLError, urlError.code == .timedOut {
            return "Förfrågan tog för lång tid. Kontrollera din anslutning och försök igen."
        }
        if let ghError = error as? GitHubServiceError {
            return ghError.errorDescription ?? error.localizedDescription
        }
        return error.localizedDescription
    }
}

#Preview {
    GitHubSetupSheet()
}
