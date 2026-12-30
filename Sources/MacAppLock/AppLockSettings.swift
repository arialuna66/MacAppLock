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

enum ListStyle: String, Codable, CaseIterable {
    case iconAndName = "图标和名称"
    case icon = "仅图标"
    case name = "仅名称"
    case path = "完整路径"
}

enum LoginMode: String, CaseIterable {
    case off = "不自动启动"
    case automatic = "登录后自动保护"
    case confirm = "验证后开始保护"
}

struct AppLockSettings: Codable, Equatable, Sendable {
    var unlockDuration: UnlockDuration
    var lockAfterSystemSleep: Bool

    var fontSize = 14
    var listStyle = ListStyle.iconAndName
    var showMenuIcon = true
    var confirmStart = false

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
        fontSize = try container.decodeIfPresent(Int.self, forKey: .fontSize) ?? 14
        listStyle = try container.decodeIfPresent(ListStyle.self, forKey: .listStyle) ?? .iconAndName
        showMenuIcon = try container.decodeIfPresent(Bool.self, forKey: .showMenuIcon) ?? true
        confirmStart = try container.decodeIfPresent(Bool.self, forKey: .confirmStart) ?? false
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
