import Foundation

protocol ProtectedAppStore {
    func load() throws -> [ProtectedApp]
    func save(_ apps: [ProtectedApp]) throws
}
