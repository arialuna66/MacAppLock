import Foundation

struct UserDefaultsProtectedAppStore: ProtectedAppStore {
    enum StoreError: Error, LocalizedError {
        case invalidData

        var errorDescription: String? {
            "保存的应用列表无法读取。"
        }
    }

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "MacAppLock.protectedApps") {
        self.defaults = defaults
        self.key = key
    }

    func load() throws -> [ProtectedApp] {
        guard let data = defaults.data(forKey: key) else {
            return []
        }

        do {
            return try JSONDecoder().decode([ProtectedApp].self, from: data)
        } catch {
            throw StoreError.invalidData
        }
    }

    func save(_ apps: [ProtectedApp]) throws {
        let data = try JSONEncoder().encode(apps)
        defaults.set(data, forKey: key)
    }
}
