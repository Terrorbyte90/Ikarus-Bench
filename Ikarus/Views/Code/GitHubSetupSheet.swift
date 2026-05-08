import SwiftUI

// MARK: - GitHubSetupSheet
/// Sheet för att ansluta GitHub-repo till Ikarus Code.
/// Visar anslutna repos + lät användaren lägga till nytt repo via URL eller sök.
struct GitHubSetupSheet: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var storage = StorageService.shared
    @StateObject private var github = GitHubService.shared

    @State private var repoQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchResults: [GitHubRepo] = []
    @State private var connectedRepos: [GitHubRepo] = []
    @State private var selectedRepo: GitHubRepo? = nil
    @State private var branchPickerRepo: GitHubRepo?
    @State private var branchOptions: [String] = []
    @State private var showBranchPicker = false
    @State private var errorMessage: String? = nil
    @State private var statusMessage: String? = nil
    @State private var showConnectedAlert = false
    @State private var newRepoName: String = ""
    @State private var newRepoPrivate: Bool = true
    @State private var isRepoActionRunning: Bool = false

    private let teal        = Color(hex: "2A7A7F")
    private let sheetBg     = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted   = Color(hex: "8E8E93")
    private let textFaint   = Color(hex: "BCBCBE")

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Handle + Header
                handle

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Titel
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 10) {
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundColor(teal)
                                Text("Ikarus Code")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(textPrimary)
                            }
                            Text("Anslut ett GitHub-repo för att börja.")
                                .font(.system(size: 14))
                                .foregroundColor(textMuted)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)

                        // Sökfält
                        searchField
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)

                        repoActions
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)

                        // Felmeddelande
                        if let error = errorMessage {
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundColor(Color(hex: "FF3B30"))
                                .padding(.horizontal, 20)
                                .padding(.bottom, 8)
                        }
                        if let status = statusMessage {
                            Text(status)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(teal)
                                .padding(.horizontal, 20)
                                .padding(.bottom, 8)
                        }

                        // Sökresultat
                        if !searchResults.isEmpty {
                            sectionHeader("Sökresultat")
                            repoList(searchResults, connected: false)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 16)
                        }

                        // Anslutna repos
                        if !connectedRepos.isEmpty {
                            sectionHeader("Anslutna repos")
                            repoList(connectedRepos, connected: true)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 16)
                        }

                        // Empty state
                        if connectedRepos.isEmpty && searchResults.isEmpty && !isSearching {
                            emptyState
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
        .task {
            do {
                try await github.validateToken()
                connectedRepos = try await github.fetchRepos()
            } catch {
                errorMessage = error.localizedDescription
            }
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

    private var repoActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nytt projekt")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(textFaint)
                .textCase(.uppercase)
                .tracking(0.5)

            HStack(spacing: 10) {
                TextField("repo-namn", text: $newRepoName)
                    .font(.system(size: 15))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(Color(hex: "F8F8F6"))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Toggle("Privat", isOn: $newRepoPrivate)
                    .font(.system(size: 13))
                    .tint(teal)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 8) {
                Button {
                    createRepo()
                } label: {
                    actionButtonLabel("Skapa repo", icon: "plus.circle")
                }
                .disabled(isRepoActionRunning || newRepoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    duplicateRepo()
                } label: {
                    actionButtonLabel("Klona valt", icon: "square.on.square")
                }
                .disabled(isRepoActionRunning || github.currentRepo == nil || newRepoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func actionButtonLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: isRepoActionRunning ? "hourglass" : icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .background(teal)
        .clipShape(Capsule())
    }

    // MARK: - Handle
    private var handle: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Capsule()
                    .fill(Color(hex: "D1D1D6"))
                    .frame(width: 36, height: 4)
                Spacer()
            }
            .padding(.top, 10)
            .padding(.bottom, 16)

            HStack {
                Spacer()
                Button("Stäng") { dismiss() }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(textMuted)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
    }

    // MARK: - Search Field
    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: isSearching ? "hourglass" : "magnifyingglass")
                .font(.system(size: 15))
                .foregroundColor(isSearching ? teal : textFaint)

            TextField("Sök repo (t.ex. username/repo)", text: $repoQuery)
                .font(.system(size: 15))
                .foregroundColor(textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit { performSearch() }

            if !repoQuery.isEmpty {
                Button { repoQuery = ""; searchResults = [] } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(textFaint)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Repo List
    private func repoList(_ repos: [GitHubRepo], connected: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(repos) { repo in
                repoRow(repo, connected: connected)
                if repo.id != repos.last?.id {
                    Divider().padding(.leading, 54)
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func repoRow(_ repo: GitHubRepo, connected: Bool) -> some View {
        HStack(spacing: 12) {
            // GitHub-ikon
            ZStack {
                Circle()
                    .fill(Color(hex: "1A1A1A").opacity(0.07))
                    .frame(width: 38, height: 38)
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(textPrimary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(repo.fullName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textPrimary)
                HStack(spacing: 6) {
                    Image(systemName: "arrow.branch")
                        .font(.system(size: 10))
                    Text(repo.selectedBranch ?? repo.defaultBranch)
                        .font(.system(size: 12))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .foregroundColor(textFaint)
                .contentShape(Rectangle())
                .onTapGesture {
                    loadBranches(for: repo)
                }
            }

            Spacer()

            if connected {
                Button(github.currentRepo?.id == repo.id ? "Branch" : "Välj") {
                    connectRepo(repo)
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(github.currentRepo?.id == repo.id ? teal : .white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(github.currentRepo?.id == repo.id ? teal.opacity(0.10) : teal)
                .clipShape(Capsule())
            } else {
                Button("Anslut") {
                    connectRepo(repo)
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(teal)
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .onTapGesture {
            connectRepo(repo)
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.system(size: 44))
                .foregroundColor(textFaint)
            Text("Sök efter ditt repo")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(textPrimary)
            Text("Skriv \"username/repo\" eller bara repots namn\nför att hitta och ansluta.")
                .font(.system(size: 14))
                .foregroundColor(textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
        .padding(.horizontal, 40)
    }

    // MARK: - Helpers
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(textFaint)
            .textCase(.uppercase)
            .tracking(0.5)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func performSearch() {
        guard !repoQuery.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isSearching = true
        errorMessage = nil
        statusMessage = nil

        Task {
            do {
                searchResults = try await github.searchRepos(query: repoQuery)
                isSearching = false
            } catch {
                errorMessage = error.localizedDescription
                searchResults = []
                isSearching = false
            }
        }
    }

    private func connectRepo(_ repo: GitHubRepo) {
        Task {
            do {
                let branches = try await github.fetchBranches(for: repo)
                var updated = repo
                updated.selectedBranch = repo.selectedBranch ?? branches.first(where: { $0 == repo.defaultBranch }) ?? branches.first ?? repo.defaultBranch
                github.selectRepo(updated, branch: updated.selectedBranch)
                updateConnectedRepo(updated)
                searchResults.removeAll { $0.id == repo.id }
                statusMessage = "Ansluten till \(updated.fullName) på \(updated.selectedBranch ?? updated.defaultBranch)."
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func loadBranches(for repo: GitHubRepo) {
        Task {
            do {
                branchPickerRepo = repo
                branchOptions = try await github.fetchBranches(for: repo)
                showBranchPicker = true
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func updateConnectedRepo(_ repo: GitHubRepo) {
        if let index = connectedRepos.firstIndex(where: { $0.id == repo.id }) {
            connectedRepos[index] = repo
        } else {
            connectedRepos.append(repo)
        }
    }

    private func createRepo() {
        isRepoActionRunning = true
        errorMessage = nil
        statusMessage = "Skapar repo..."
        Task {
            do {
                let repo = try await github.createRepo(name: newRepoName, isPrivate: newRepoPrivate)
                updateConnectedRepo(repo)
                newRepoName = ""
                statusMessage = "Skapade och valde \(repo.fullName)."
            } catch {
                errorMessage = error.localizedDescription
                statusMessage = nil
            }
            isRepoActionRunning = false
        }
    }

    private func duplicateRepo() {
        isRepoActionRunning = true
        errorMessage = nil
        statusMessage = "Klonar aktiv branch..."
        Task {
            do {
                let repo = try await github.duplicateSelectedRepo(to: newRepoName, isPrivate: newRepoPrivate)
                updateConnectedRepo(repo)
                newRepoName = ""
                statusMessage = "Klonade och valde \(repo.fullName) på \(repo.selectedBranch ?? repo.defaultBranch)."
            } catch {
                errorMessage = error.localizedDescription
                statusMessage = nil
            }
            isRepoActionRunning = false
        }
    }
}

#Preview {
    GitHubSetupSheet()
}
