import SwiftUI

@main
struct IkarusApp: App {
    @StateObject private var storageService = StorageService.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(storageService)
                .onAppear {
                    // Pre-generate news in background so articles are ready when user opens Discover
                    NewsGenerationService.shared.preGenerateAllCategories()
                }
        }
    }
}
