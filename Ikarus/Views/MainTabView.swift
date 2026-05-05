import SwiftUI

struct MainTabView: View {
    @StateObject private var storage = StorageService.shared
    @State private var selectedTab: Tab = .chat
    @State private var previousTab: Tab = .chat
    @State private var chatBadge: Int = 0

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let tabBarBg = Color.white
    private let textPrimary = Color(hex: "1A1A1A")
    private let textFaint = Color(hex: "BCBCBE")

    enum Tab: String, CaseIterable {
        case chat      = "chat"
        case threads   = "threads"
        case discover  = "discover"
        case settings  = "settings"

        var label: String {
            switch self {
            case .chat:     return "Ikarus"
            case .threads:  return "Trådar"
            case .discover: return "Discover"
            case .settings: return "Inställningar"
            }
        }

        var icon: String {
            switch self {
            case .chat:     return "sparkles"
            case .threads:  return "bubble.left.and.bubble.right"
            case .discover: return "newspaper"
            case .settings: return "gearshape"
            }
        }

        var iconSelected: String {
            switch self {
            case .chat:     return "sparkles"
            case .threads:  return "bubble.left.and.bubble.right.fill"
            case .discover: return "newspaper.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Page content
            Group {
                switch selectedTab {
                case .chat:     ChatView()
                case .threads:  ThreadListView()
                case .discover: DiscoverView()
                case .settings: SettingsView()
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .animation(nil, value: selectedTab)

            // Custom tab bar
            tabBar
        }
        .ignoresSafeArea(edges: .bottom)
        .preferredColorScheme(colorScheme(for: storage.settings.theme))
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        VStack(spacing: 0) {
            Divider()
                .opacity(0.5)

            HStack(spacing: 0) {
                ForEach(Tab.allCases, id: \.rawValue) { tab in
                    tabItem(tab)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, bottomPadding)
            .background(tabBarBg)
        }
        .background(tabBarBg.ignoresSafeArea(edges: .bottom))
    }

    private func tabItem(_ tab: Tab) -> some View {
        let isSelected = selectedTab == tab

        return Button(action: {
            if selectedTab == tab { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                previousTab = selectedTab
                selectedTab = tab
            }
        }) {
            VStack(spacing: 3) {
                ZStack {
                    // Active pill indicator
                    if isSelected {
                        Capsule()
                            .fill(teal.opacity(0.1))
                            .frame(width: 44, height: 28)
                            .transition(.scale.combined(with: .opacity))
                    }

                    Image(systemName: isSelected ? tab.iconSelected : tab.icon)
                        .font(.system(size: 18))
                        .foregroundColor(isSelected ? teal : textFaint)
                        .scaleEffect(isSelected ? 1.05 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isSelected)
                }
                .frame(height: 28)

                Text(tab.label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? teal : textFaint)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private var bottomPadding: CGFloat {
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = scenes.first as? UIWindowScene
        let window = windowScene?.windows.first
        let inset = window?.safeAreaInsets.bottom ?? 0
        return max(inset, 8)
    }

    private func colorScheme(for theme: AppSettings.AppTheme) -> ColorScheme? {
        switch theme {
        case .light:  return .light
        case .dark:   return .dark
        case .system: return nil
        }
    }
}

#Preview {
    MainTabView()
}
