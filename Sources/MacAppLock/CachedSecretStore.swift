import Foundation

final class CachedSecretStore: SecretStore {
    private let store: SecretStore
    private let lock = NSLock()
    private var isLoaded = false
    private var cached: Data?

    init(store: SecretStore) {
        self.store = store
    }

    func read() throws -> Data? {
        lock.lock()
        defer { lock.unlock() }
        if !isLoaded {
            cached = try store.read()
            isLoaded = true
        }
        return cached
    }

    func save(_ data: Data) throws {
        lock.lock()
        defer { lock.unlock() }
        isLoaded = false
        try store.save(data)
        cached = data
        isLoaded = true
    }

    func delete() throws {
        lock.lock()
        defer { lock.unlock() }
        isLoaded = false
        try store.delete()
        cached = nil
        isLoaded = true
    }
}