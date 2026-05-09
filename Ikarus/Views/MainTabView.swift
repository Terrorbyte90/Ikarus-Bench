import SwiftUI

struct MainTabView: View {
    @ObservedObject private var storage = StorageService.shared

    var body: some View {
        ChatView()
            .preferredColorScheme(colorScheme(for: storage.settings.theme))
    }

    // MARK: - Helpers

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
