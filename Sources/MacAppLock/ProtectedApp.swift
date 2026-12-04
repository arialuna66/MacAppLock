import Foundation

struct ProtectedApp: Codable, Equatable, Identifiable, Sendable {
    let path: String

    var id: String {
        path
    }
}
