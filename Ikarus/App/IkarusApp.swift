import SwiftUI

@main
struct IkarusApp: App {
    @StateObject private var storageService = StorageService.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(storageService)
        }
    }
}
