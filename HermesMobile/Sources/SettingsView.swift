import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            List {
                if store.profiles.isEmpty {
                    Text("No servers yet. Add a Hermes Agent gateway or an OpenAI-compatible endpoint.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.profiles) { p in
                    Button {
                        store.setActive(p)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name)
                                    .font(.headline)
                                Text(p.normalizedBaseURL)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if store.active?.id == p.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.delete(p)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                PairSheet()
            }
        }
    }
}

/// Same pairing form as onboarding, embeddable from Settings.
private struct PairSheet: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss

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
                    TextField("Name", text: $name)
                    TextField("Server URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("API key", text: $apiKey)
                } header: {
                    Text("Pair a server")
                }

                Section {
                    Toggle("Hermes Agent", isOn: $isHermes)
                        .onChange(of: isHermes) { _, on in
                            model = on ? "hermes-agent" : ""
                        }
                    TextField("Dashboard URL (optional)", text: $dashboardURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                PasteSetupSection(name: $name, baseURL: $baseURL, apiKey: $apiKey, dashboardURL: $dashboardURL)

                if let failure {
                    Text(failure).foregroundStyle(.red)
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
            .navigationTitle("Add server")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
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
                dismiss()
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}