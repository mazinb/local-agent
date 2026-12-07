import Foundation
import Combine

final class ProfileStore: ObservableObject {
    @Published var profiles: [Profile] = []
    @Published var active: Profile?

    private let activeKey = "active.profile.id"

    init() {
        profiles = KeychainStore.load([Profile].self) ?? []
        if let idStr = UserDefaults.standard.string(forKey: activeKey),
           let id = UUID(uuidString: idStr) {
            active = profiles.first(where: { $0.id == id }) ?? profiles.first
        } else {
            active = profiles.first
        }
    }

    func save(_ p: Profile, activate: Bool = true) {
        if let idx = profiles.firstIndex(where: { $0.id == p.id }) {
            profiles[idx] = p
        } else {
            profiles.append(p)
        }
        persist()
        if activate { setActive(p) }
    }

    func delete(_ p: Profile) {
        profiles.removeAll { $0.id == p.id }
        persist()
        if active?.id == p.id { active = profiles.first }
    }

    func setActive(_ p: Profile) {
        active = p
        UserDefaults.standard.set(p.id.uuidString, forKey: activeKey)
    }

    private func persist() {
        KeychainStore.save(profiles)
    }
}