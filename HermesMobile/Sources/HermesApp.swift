import SwiftUI

@main
struct LocalAgentApp: App {
    @StateObject private var profileStore = ProfileStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if profileStore.active != nil {
                    ContentView()
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(profileStore)
            .preferredColorScheme(nil)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}