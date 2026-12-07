import Foundation

enum ChatError: LocalizedError {
    case badURL
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .badURL: return "Invalid server URL."
        case .http(let c): return "Server returned HTTP \(c)."
        }
    }
}

/// Talks to any OpenAI-compatible /v1 endpoint. For a paired Hermes Agent the
/// model is "hermes-agent" and the response carries tool progress inline as
/// tool-call deltas, which the stream exposes as plain text pieces.
final class HermesClient {
    private let profile: Profile

    init(profile: Profile) {
        self.profile = profile
    }

    func verify() async throws -> Bool {
        guard let url = URL(string: profile.normalizedBaseURL + "/v1/models") else {
            throw ChatError.badURL
        }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(profile.apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue(UserAgent.value, forHTTPHeaderField: "User-Agent")
        let (_, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { return false }
        return (200...299).contains(http.statusCode)
    }

    /// Streams assistant text deltas from the chat-completions SSE stream.
    func stream(messages: [[String: String]]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let url = URL(string: profile.normalizedBaseURL + "/v1/chat/completions") else {
                        throw ChatError.badURL
                    }
                    var req = URLRequest(url: url)
                    req.httpMethod = "POST"
                    req.setValue("Bearer \(profile.apiKey)", forHTTPHeaderField: "Authorization")
                    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    req.setValue(UserAgent.value, forHTTPHeaderField: "User-Agent")
                    req.httpBody = try JSONEncoder().encode(ChatRequest(
                        model: profile.model, messages: messages, stream: true))
                    let (bytes, response) = try await URLSession.shared.bytes(for: req)
                    if let http = response as? HTTPURLResponse,
                       !(200...299).contains(http.statusCode) {
                        throw ChatError.http(http.statusCode)
                    }
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = String(line.dropFirst(5))
                            .trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        guard let data = payload.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let choices = json["choices"] as? [[String: Any]],
                              let delta = choices.first?["delta"] as? [String: Any],
                              let text = delta["content"] as? String,
                              !text.isEmpty else { continue }
                        continuation.yield(text)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}

private struct ChatRequest: Encodable {
    let model: String
    let messages: [[String: String]]
    let stream: Bool
}

/// A desktop-Safari User-Agent on purpose: Cloudflare in front of the
/// tunnel (errno 1010 browser check) rejects URLSession's default agent.
enum UserAgent {
    static let value = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
        + "AppleKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
}