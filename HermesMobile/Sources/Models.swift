import Foundation

/// A paired endpoint: either a Hermes Agent gateway (OpenAI-compatible /v1
/// served by the agent, tools + memory included) or any custom
/// OpenAI-compatible endpoint the user supplies.
struct Profile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var baseURL: String
    var apiKey: String
    var model: String
    var isHermes: Bool
}

extension Profile {
    var normalizedBaseURL: String {
        var s = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s = String(s.dropLast()) }
        return s
    }
}