import SwiftUI

/// The "quick onboarding" screen: paste an existing Hermes Agent gateway (or
/// any OpenAI-compatible endpoint) and it pairs after one /v1/models probe.
/// Setup hint inline so an unconfigured box is still a 2-minute pairing.
struct OnboardingView: View {
    @EnvironmentObject private var store: ProfileStore

    @State private var name = ""
    @State private var baseURL = ""
    @State private var apiKey = ""
    @State private var dashboardURL = ""
    @State private var model = "hermes-agent"
    @State private var isHermes = true
    @State private var checking = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name (this device)", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Server URL", text: $baseURL, prompt: Text("https://…"))
                    SecureField("API key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Pair a server")
                } footer: {
                    Text(footerText)
                }

                Section {
                    Toggle("Hermes Agent (tools + memory)", isOn: $isHermes)
                        .onChange(of: isHermes) { _, on in
                            model = on ? "hermes-agent" : ""
                        }
                    if !isHermes {
                        TextField("Model name", text: $model)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    TextField("Dashboard URL (optional)", text: $dashboardURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Endpoint type")
                } footer: {
                    Text("Dashboard URL unlocks the full Hermes web app as a tab in the app. Set it if your agent serves the web dashboard (e.g. https://your-box.ts.net).")
                }

                PasteSetupSection(name: $name, baseURL: $baseURL, apiKey: $apiKey, dashboardURL: $dashboardURL)

                if let failure {
                    Section {
                        Text(failure).foregroundStyle(.red)
                    }
                }

                Section {
                    Button {
                        connect()
                    } label: {
                        HStack {
                            Spacer()
                            if checking { ProgressView() } else { Text("Connect") }
                            Spacer()
                        }
                    }
                    .disabled(baseURL.isEmpty || apiKey.isEmpty || checking)
                }
            }
            .navigationTitle("Local Agent")
        }
    }

    private var footerText: String {
        isHermes
            ? "On the Hermes machine: set API_SERVER_ENABLED=true and API_SERVER_KEY=<a long random string> in ~/.hermes/.env; if the gateway keeps an old config, also add api_server under gateway.platforms in config.yaml. Restart the gateway, then paste the server URL + key here. Any OpenAI-compatible server works too."
            : "Any OpenAI-compatible base URL and key. Chat only, no agent tools."
    }

    private func connect() {
        checking = true
        failure = nil
        let p = Profile(
            name: name.isEmpty ? "My server" : name,
            baseURL: baseURL,
            apiKey: apiKey,
            model: model.isEmpty ? "hermes-agent" : model,
            isHermes: isHermes,
            dashboardURL: dashboardURL)
        Task {
            defer { checking = false }
            do {
                let ok = try await HermesClient(profile: p).verify()
                guard ok else {
                    failure = "Could not reach \(p.normalizedBaseURL) — check the URL and key."
                    return
                }
                store.save(p)
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}