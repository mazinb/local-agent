import Foundation

/// A paired endpoint: either a Hermes Agent gateway (OpenAI-compatible /v1
/// served by the agent, tools + memory included) or any custom
/// OpenAI-compatible endpoint the user supplies.
struct Profile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var baseURL: String
    var apiKey: String
    var model: String
    var isHermes: Bool
    var dashboardURL: String = ""
}

extension Profile {
    var normalizedBaseURL: String {
        var s = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s = String(s.dropLast()) }
        return s
    }

    /// Dashboard host for the Web tab, nil when unset (old profiles too).
    var normalizedDashboardURL: String? {
        var s = dashboardURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        while s.hasSuffix("/") { s = String(s.dropLast()) }
        return s
    }

    init(id: UUID = UUID(),
         name: String,
         baseURL: String,
         apiKey: String,
         model: String = "hermes-agent",
         isHermes: Bool = true,
         dashboardURL: String = "") {
        self.id = id
        self.name = name
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.isHermes = isHermes
        self.dashboardURL = dashboardURL
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, baseURL, apiKey, model, isHermes, dashboardURL
    }

    /// Profiles stored before the dashboardURL field still decode.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        baseURL = try c.decode(String.self, forKey: .baseURL)
        apiKey = try c.decode(String.self, forKey: .apiKey)
        model = try c.decode(String.self, forKey: .model)
        isHermes = try c.decode(Bool.self, forKey: .isHermes)
        dashboardURL = try c.decodeIfPresent(String.self, forKey: .dashboardURL) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(baseURL, forKey: .baseURL)
        try c.encode(apiKey, forKey: .apiKey)
        try c.encode(model, forKey: .model)
        try c.encode(isHermes, forKey: .isHermes)
        try c.encode(dashboardURL, forKey: .dashboardURL)
    }
}