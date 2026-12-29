import Foundation
import Testing
@testable import MacAppLock

private final class CountingSecretStore: SecretStore {
    enum Failure: Error { case expected }
    var data: Data?
    var readCount = 0
    var failRead = false
    var failSave = false
    var failDelete = false

    func read() throws -> Data? {
        readCount += 1
        if failRead { throw Failure.expected }
        return data
    }

    func save(_ data: Data) throws {
        if failSave {
            self.data = nil
            throw Failure.expected
        }
        self.data = data
    }

    func delete() throws {
        if failDelete {
            data = nil
            throw Failure.expected
        }
        data = nil
    }
}

@Test func secretStoreCachesExistingAndMissingValues() throws {
    let backing = CountingSecretStore()
    let value = Data("hash".utf8)
    backing.data = value
    let cached = CachedSecretStore(store: backing)
    #expect(try cached.read() == value)
    #expect(try cached.read() == value)
    #expect(backing.readCount == 1)
    let emptyBacking = CountingSecretStore()
    let empty = CachedSecretStore(store: emptyBacking)
    #expect(try empty.read() == nil)
    #expect(try empty.read() == nil)
    #expect(emptyBacking.readCount == 1)
}

@Test func secretStoreRetriesFailedRead() throws {
    let backing = CountingSecretStore()
    backing.failRead = true
    let cached = CachedSecretStore(store: backing)
    #expect(throws: CountingSecretStore.Failure.self) { try cached.read() }
    backing.failRead = false
    #expect(try cached.read() == nil)
    #expect(try cached.read() == nil)
    #expect(backing.readCount == 2)
}

@Test func secretStoreUpdatesCacheAfterSaveAndDelete() throws {
    let backing = CountingSecretStore()
    let old = Data("old".utf8)
    let new = Data("new".utf8)
    backing.data = old
    let cached = CachedSecretStore(store: backing)
    #expect(try cached.read() == old)
    try cached.save(new)
    #expect(try cached.read() == new)
    try cached.delete()
    #expect(try cached.read() == nil)
    #expect(backing.readCount == 1)
}

@Test func secretStoreInvalidatesCacheAfterFailedMutation() throws {
    let backing = CountingSecretStore()
    let value = Data("old".utf8)
    backing.data = value
    let cached = CachedSecretStore(store: backing)
    #expect(try cached.read() == value)
    backing.failSave = true
    #expect(throws: CountingSecretStore.Failure.self) { try cached.save(Data("new".utf8)) }
    #expect(try cached.read() == nil)
    #expect(backing.readCount == 2)
    backing.failSave = false
    try cached.save(value)
    backing.failDelete = true
    #expect(throws: CountingSecretStore.Failure.self) { try cached.delete() }
    #expect(try cached.read() == nil)
    #expect(backing.readCount == 3)
}

@Test func passwordServiceReusesOneSecretRead() throws {
    let backing = CountingSecretStore()
    let setup = PasswordService(secretStore: backing)
    try setup.setPassword("test-only")
    backing.readCount = 0
    let service = PasswordService(secretStore: backing)
    #expect(try service.hasPassword())
    #expect(try service.verify("wrong") == false)
    #expect(try service.verify("test-only"))
    #expect(backing.readCount == 1)
}
