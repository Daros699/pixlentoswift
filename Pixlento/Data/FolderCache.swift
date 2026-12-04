import Foundation
import Observation

struct FolderEntity: Codable, Equatable {
    let code: String
    let brelokCount: Int
    let scanCount: Int
    let packageName: String
    let daysRemaining: Int
    let subscriptionActive: Bool
    let lastSyncedAt: Date
}

@MainActor
@Observable
final class FolderCache {
    private(set) var folder: FolderEntity?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let key = "folder_cache"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key) {
            folder = try? JSONDecoder().decode(FolderEntity.self, from: data)
        }
    }

    func upsert(_ entity: FolderEntity) {
        folder = entity
        persist()
    }

    @discardableResult
    func updateIfPresent(_ entity: FolderEntity) -> Bool {
        guard folder?.code == entity.code else { return false }
        folder = entity
        persist()
        return true
    }

    func clear() {
        folder = nil
        defaults.removeObject(forKey: key)
    }

    private func persist() {
        guard let folder, let data = try? JSONEncoder().encode(folder) else { return }
        defaults.set(data, forKey: key)
    }
}

@MainActor
@Observable
final class AppPreferences {
    private(set) var onboardingCompleted: Bool

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let key = "onboarding_completed"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        onboardingCompleted = defaults.bool(forKey: key)
    }

    func setOnboardingCompleted() {
        onboardingCompleted = true
        defaults.set(true, forKey: key)
    }
}
