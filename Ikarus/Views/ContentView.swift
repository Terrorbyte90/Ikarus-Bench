import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var showNewChat = false
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Chat tab
            ChatView()
                .tabItem {
                    Label("Chatt", systemImage: "bubble.left")
                }
                .tag(0)
            
            // Code tab
            CodeView()
                .tabItem {
                    Label("Kod", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                .tag(1)
            
            // Discover tab
            DiscoverView()
                .tabItem {
                    Label("Utforska", systemImage: "sparkles")
                }
                .tag(2)
            
            // Threads tab
            ThreadView()
                .tabItem {
                    Label("Trådar", systemImage: "bubble.left.and.bubble.right")
                }
                .tag(3)
            
            // Settings tab
            SettingsView()
                .tabItem {
                    Label("Inställningar", systemImage: "gearshape")
                }
                .tag(4)
        }
        .tint(Theme.primary)
    }
}

#Preview {
    ContentView()
}
