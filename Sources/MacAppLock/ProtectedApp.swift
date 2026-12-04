import Foundation

struct ProtectedApp: Codable, Equatable, Identifiable, Sendable {
    let path: String
    let bundleIdentifier: String?

    init(path: String, bundleIdentifier: String? = nil) {
        self.path = path
        self.bundleIdentifier = bundleIdentifier
    }

    var id: String {
        path
    }
}
