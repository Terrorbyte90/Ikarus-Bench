import SwiftUI

@main
struct IkarusApp: App {
    @StateObject private var storageService = StorageService.shared
    @StateObject private var localModelService = LocalModelService.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(storageService)
                .onAppear {
                    Task {
                        await localModelService.loadModel()
                    }
                }
        }
    }
}
