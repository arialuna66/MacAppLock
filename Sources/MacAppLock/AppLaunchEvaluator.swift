import Foundation

enum AppLaunchDecision: Equatable {
    case allowed
    case requiresAuthentication
}

struct AppLaunchEvaluator {
    enum EvaluatorError: Error, Equatable, LocalizedError {
        case emptyPath

        var errorDescription: String? {
            "应用路径不能为空。"
        }
    }

    private let protectedPaths: Set<String>

    init(protectedApps: [ProtectedApp]) {
        protectedPaths = Set(protectedApps.map(\.path))
    }

    func decision(for path: String) throws -> AppLaunchDecision {
        let normalizedPath = try normalize(path)
        if protectedPaths.contains(normalizedPath) {
            return .requiresAuthentication
        }
        return .allowed
    }

    private func normalize(_ path: String) throws -> String {
        let trimmedPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPath.isEmpty else {
            throw EvaluatorError.emptyPath
        }

        return URL(fileURLWithPath: trimmedPath).standardizedFileURL.path
    }
}
