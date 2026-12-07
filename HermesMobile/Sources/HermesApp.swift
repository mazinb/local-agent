import SwiftUI

@main
struct LocalAgentApp: App {
    @StateObject private var store = ProfileStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: ProfileStore

    var body: some View {
        Group {
            if store.active == nil {
                OnboardingView()
            } else {
                TabView {
                    ChatView()
                        .tabItem { Label("Chat", systemImage: "bubble.left.and.text.bubble.right") }
                    if store.active?.normalizedDashboardURL != nil {
                        DashboardView()
                            .tabItem { Label("Dashboard", systemImage: "globe.americas.fill") }
                    }
                    SettingsView()
                        .tabItem { Label("Settings", systemImage: "gearshape") }
                }
            }
        }
    }
}