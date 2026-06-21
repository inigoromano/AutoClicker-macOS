import Foundation

final class ConfigurationStore {
    private let defaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard, key: String = "storedPreferences") {
        self.defaults = defaults
        self.key = key
    }

    func load() -> StoredPreferences {
        guard let data = defaults.data(forKey: key),
              let preferences = try? decoder.decode(StoredPreferences.self, from: data) else {
            return .defaults
        }
        return preferences
    }

    func save(_ preferences: StoredPreferences) {
        guard let data = try? encoder.encode(preferences) else { return }
        defaults.set(data, forKey: key)
    }
}
