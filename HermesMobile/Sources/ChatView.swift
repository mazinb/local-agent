import SwiftUI

struct Message: Identifiable, Codable {
    enum Role: String, Codable { case user, assistant }
    var id = UUID()
    var role: Role
    var text: String
}

struct ChatView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var draft = ""

    var body: some View {
        Group {
            if let profile = store.active {
                TranscriptView(profile: profile)
                    .navigationTitle(profile.name)
            } else {
                ContentUnavailableView(
                    "No server paired",
                    systemImage: "antenna.radiowaves.left.and.right",
                    description: Text("Add a Hermes Agent or OpenAI-compatible server in Settings."))
            }
        }
    }
}

struct TranscriptView: View {
    @ObservedObject private var model: ChatModel
    @State private var draft = ""
    let profile: Profile

    init(profile: Profile) {
        self.profile = profile
        _model = StateObject(wrappedValue: ChatModel(profile: profile))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(model.messages) { m in
                            Bubble(message: m)
                                .id(m.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: model.messages.last?.text) {
                    if let id = model.messages.last?.id {
                        proxy.scrollTo(id, anchor: .bottom)
                    }
                }
            }
            Divider()
            HStack(spacing: 8) {
                TextField("Message", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .textFieldStyle(.roundedBorder)
                Button {
                    let text = draft
                    draft = ""
                    model.send(text)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                }
                .disabled(model.busy || draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
    }
}

struct Bubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 40) }
            Text(message.text.isEmpty ? "…" : message.text)
                .textSelection(.enabled)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(message.role == .user ? Color.accentColor : Color(.secondarySystemBackground))
                .foregroundStyle(message.role == .user ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            if message.role == .assistant { Spacer(minLength: 40) }
        }
    }
}

final class ChatModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var busy = false

    private let profile: Profile

    init(profile: Profile) {
        self.profile = profile
        messages = ChatHistory.load(profileID: profile.id)
    }

    func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !trimmed.isEmpty else { return }
        messages.append(Message(role: .user, text: trimmed))
        persist()
        busy = true
        Task { await runStream(history: messages) }
    }

    @MainActor
    private func runStream(history: [Message]) async {
        messages.append(Message(role: .assistant, text: ""))
        let api = HermesClient(profile: profile)
        var draft = ""
        do {
            for try await piece in api.stream(
                messages: history.map { ["role": $0.role.rawValue, "content": $0.text] }) {
                draft += piece
                if let last = messages.indices.last {
                    messages[last].text = draft
                }
            }
        } catch {
            if draft.isEmpty {
                messages.removeLast()
            }
        }
        busy = false
        persist()
    }

    private func persist() {
        ChatHistory.save(messages, profileID: profile.id)
    }
}

/// Chat history lives on-device, one file per paired endpoint.
enum ChatHistory {
    private static func file(profileID: UUID) -> URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("hermes-chat-\(profileID.uuidString).json")
    }

    static func load(profileID: UUID) -> [Message] {
        (try? Data(contentsOf: file(profileID: profileID)))
            .flatMap { try? JSONDecoder().decode([Message].self, from: $0) } ?? []
    }

    static func save(_ messages: [Message], profileID: UUID) {
        guard let data = try? JSONEncoder().encode(Array(messages.suffix(200))) else { return }
        try? data.write(to: file(profileID: profileID), options: .atomic)
    }
}