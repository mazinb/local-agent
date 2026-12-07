import SwiftUI
import WebKit

/// The full Hermes web app (dashboard) in a WebView — log in once and the
/// session cookie is kept by WKWebView, so it stays signed in across relaunches.
struct DashboardView: View {
    @EnvironmentObject private var store: ProfileStore

    var body: some View {
        Group {
            if let url = store.active?.normalizedDashboardURL {
                DashboardWebRef(urlString: url)
                    .ignoresSafeArea(edges: .bottom)
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button {
                                store.setActive(store.active!)
                            } label: {
                                Image(systemName: "arrow.clockwise")
                            }
                            .accessibilityLabel("Reload")
                        }
                    }
            } else {
                ContentUnavailableView(
                    "No dashboard URL",
                    systemImage: "globe",
                    description: Text("Pair a server with a dashboard URL in Settings to load the full Hermes web app here."))
            }
        }
        .navigationTitle(store.active?.name ?? "Dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DashboardWebRef: UIViewRepresentable {
    let urlString: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView(frame: .zero, configuration: context.coordinator.config())
        view.navigationDelegate = context.coordinator
        if let url = URL(string: urlString) {
            view.load(URLRequest(url: url))
        }
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        /// JS enabled; funnel of cookies (WKWebsiteDataStore default) keeps the
        /// dashboard session signed in across app relaunches.
        func config() -> WKWebViewConfiguration {
            let c = WKWebViewConfiguration()
            c.defaultWebpagePreferences.allowsContentJavaScript = true
            return c
        }
    }
}