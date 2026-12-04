import Foundation

final class ProtectedAppList {
    enum ListError: Error, Equatable, LocalizedError {
        case emptyPath

        var errorDescription: String? {
            switch self {
            case .emptyPath:
                return "应用路径不能为空。"
            }
        }
    }

    private let store: ProtectedAppStore

    private(set) var apps: [ProtectedApp]

    init(store: ProtectedAppStore) throws {
        self.store = store
        self.apps = try store.load()
    }

    @discardableResult
    func add(path: String) throws -> Bool {
        let normalizedPath = try normalize(path)
        guard !apps.contains(where: { $0.path == normalizedPath }) else {
            return false
        }

        let bundleIdentifier = Bundle(url: URL(fileURLWithPath: normalizedPath))?.bundleIdentifier
        apps.append(ProtectedApp(path: normalizedPath, bundleIdentifier: bundleIdentifier))
        try store.save(apps)
        return true
    }

    @discardableResult
    func remove(path: String) throws -> Bool {
        let normalizedPath = try normalize(path)
        let originalCount = apps.count
        apps.removeAll { $0.path == normalizedPath }

        guard apps.count != originalCount else {
            return false
        }

        try store.save(apps)
        return true
    }

    private func normalize(_ path: String) throws -> String {
        let trimmedPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPath.isEmpty else {
            throw ListError.emptyPath
        }

        return URL(fileURLWithPath: trimmedPath).standardizedFileURL.path
    }
}
