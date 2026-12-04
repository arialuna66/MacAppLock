import Foundation

enum UnlockDuration: String, CaseIterable, Codable, Identifiable, Sendable {
    case untilTermination
    case fiveMinutes
    case fifteenMinutes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .untilTermination:
            return "直到应用退出"
        case .fiveMinutes:
            return "5 分钟"
        case .fifteenMinutes:
            return "15 分钟"
        }
    }

    var interval: TimeInterval? {
        switch self {
        case .untilTermination:
            return nil
        case .fiveMinutes:
            return 5 * 60
        case .fifteenMinutes:
            return 15 * 60
        }
    }
}

struct AppLockSettings: Codable, Equatable, Sendable {
    var unlockDuration: UnlockDuration
    var lockAfterSystemSleep: Bool

    static let `default` = AppLockSettings(
        unlockDuration: .untilTermination,
        lockAfterSystemSleep: true
    )

    init(
        unlockDuration: UnlockDuration = .untilTermination,
        lockAfterSystemSleep: Bool = true
    ) {
        self.unlockDuration = unlockDuration
        self.lockAfterSystemSleep = lockAfterSystemSleep
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        unlockDuration = try container.decodeIfPresent(UnlockDuration.self, forKey: .unlockDuration) ?? .untilTermination
        lockAfterSystemSleep = try container.decodeIfPresent(Bool.self, forKey: .lockAfterSystemSleep) ?? true
    }
}

protocol AppLockSettingsStoring {
    func load() throws -> AppLockSettings
    func save(_ settings: AppLockSettings) throws
}

struct UserDefaultsAppLockSettingsStore: AppLockSettingsStoring {
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "MacAppLock.settings") {
        self.defaults = defaults
        self.key = key
    }

    func load() throws -> AppLockSettings {
        guard let data = defaults.data(forKey: key) else {
            return .default
        }
        return try JSONDecoder().decode(AppLockSettings.self, from: data)
    }

    func save(_ settings: AppLockSettings) throws {
        defaults.set(try JSONEncoder().encode(settings), forKey: key)
    }
}
