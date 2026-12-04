import Foundation
import AppKit
import Testing
@testable import MacAppLock

@Test("初始界面可以构建")
@MainActor
func contentViewCanBeCreated() {
    _ = ContentView()
}

@Test("受保护应用使用路径作为稳定标识")
func protectedAppUsesPathAsIdentifier() {
    let app = ProtectedApp(path: "/Applications/Notes.app")

    #expect(app.id == "/Applications/Notes.app")
    #expect(app.path == "/Applications/Notes.app")
}

@Test("受保护应用会保存 Bundle ID")
func protectedAppCanStoreBundleIdentifier() {
    let app = ProtectedApp(
        path: "/Applications/Notes.app",
        bundleIdentifier: "com.apple.Notes"
    )

    #expect(app.bundleIdentifier == "com.apple.Notes")
}

@Test("列表会去重、删除并持久化应用路径")
func protectedAppListManagesPaths() throws {
    let suiteName = "MacAppLockTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    let store = UserDefaultsProtectedAppStore(defaults: defaults, key: "apps")

    let list = try ProtectedAppList(store: store)
    #expect(try list.add(path: "/Applications/Notes.app/") == true)
    #expect(try list.add(path: "/Applications/Notes.app") == false)
    #expect(list.apps.map(\.path) == ["/Applications/Notes.app"])

    let restoredList = try ProtectedAppList(store: store)
    #expect(restoredList.apps == list.apps)
    #expect(try restoredList.remove(path: "/Applications/Notes.app") == true)
    #expect(restoredList.apps.isEmpty)

    defaults.removePersistentDomain(forName: suiteName)
}

@Test("空路径不能加入列表")
func protectedAppListRejectsEmptyPath() throws {
    let store = UserDefaultsProtectedAppStore(
        defaults: try #require(UserDefaults(suiteName: "MacAppLockTests-\(UUID().uuidString)")),
        key: "apps"
    )
    let list = try ProtectedAppList(store: store)

    #expect(throws: ProtectedAppList.ListError.emptyPath) {
        try list.add(path: "   ")
    }
}

@Test("密码服务保存哈希并验证密码")
func passwordServiceSetsAndVerifiesPassword() throws {
    let store = InMemorySecretStore()
    let service = PasswordService(secretStore: store)

    #expect(try service.hasPassword() == false)
    try service.setPassword("correct horse")
    #expect(try service.hasPassword() == true)
    #expect(try service.verify("correct horse") == true)
    #expect(try service.verify("wrong horse") == false)
    #expect(store.savedData != Data("correct horse".utf8))
}

@Test("密码服务拒绝空密码")
func passwordServiceRejectsEmptyPassword() throws {
    let service = PasswordService(secretStore: InMemorySecretStore())

    #expect(throws: PasswordService.PasswordError.emptyPassword) {
        try service.setPassword("")
    }
}

@Test("启动判断会要求保护应用认证")
func launchEvaluatorRequiresAuthenticationForProtectedApp() throws {
    let evaluator = AppLaunchEvaluator(
        protectedApps: [ProtectedApp(path: "/Applications/Notes.app")]
    )

    #expect(try evaluator.decision(for: "/Applications/Notes.app/") == .requiresAuthentication)
    #expect(try evaluator.decision(for: "/Applications/Calculator.app") == .allowed)
}

@Test("启动判断拒绝空路径")
func launchEvaluatorRejectsEmptyPath() throws {
    let evaluator = AppLaunchEvaluator(protectedApps: [])

    #expect(throws: AppLaunchEvaluator.EvaluatorError.emptyPath) {
        try evaluator.decision(for: " ")
    }
}

@Test("启动判断支持通过 Bundle ID 识别应用")
func launchEvaluatorRecognizesBundleIdentifier() throws {
    let root = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("MacAppLockTests-\(UUID().uuidString).app")
    let contents = root.appendingPathComponent("Contents")
    try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }

    let plist: [String: Any] = [
        "CFBundleIdentifier": "com.example.MovedApp",
        "CFBundlePackageType": "APPL"
    ]
    let data = try PropertyListSerialization.data(
        fromPropertyList: plist,
        format: .xml,
        options: 0
    )
    try data.write(to: contents.appendingPathComponent("Info.plist"))

    let evaluator = AppLaunchEvaluator(protectedApps: [
        ProtectedApp(
            path: "/Applications/OldLocation.app",
            bundleIdentifier: "com.example.MovedApp"
        )
    ])

    #expect(try evaluator.decision(for: root.path) == .requiresAuthentication)
}

@Test("锁屏或睡眠通知会清除已解锁状态")
func protectionCoordinatorLocksOnSystemSleep() {
    let monitor = FakeLaunchMonitor()
    let notificationCenter = NotificationCenter()
    let store = FixedProtectedAppStore(apps: [ProtectedApp(path: "/Applications/Notes.app")])
    let decisions = LaunchDecisions()
    let coordinator = AppProtectionCoordinator(
        monitor: monitor,
        store: store,
        notificationCenter: notificationCenter,
        onDecision: { path, decision in
            decisions.values.append((path, decision))
        }
    )

    coordinator.start()
    coordinator.allowNextLaunch(path: "/Applications/Notes.app")
    monitor.emit(path: "/Applications/Notes.app")
    notificationCenter.post(name: NSWorkspace.willSleepNotification, object: nil)
    monitor.emit(path: "/Applications/Notes.app")
    coordinator.stop()

    #expect(decisions.values.count == 2)
    #expect(decisions.values[0].1 == .allowed)
    #expect(decisions.values[1].1 == .requiresAuthentication)
}

@Test("解锁有效期到期后会重新要求认证")
func protectionCoordinatorExpiresUnlock() {
    let monitor = FakeLaunchMonitor()
    let store = FixedProtectedAppStore(apps: [ProtectedApp(path: "/Applications/Notes.app")])
    let decisions = LaunchDecisions()
    let coordinator = AppProtectionCoordinator(
        monitor: monitor,
        store: store,
        unlockDuration: 0.01,
        onDecision: { path, decision in
            decisions.values.append((path, decision))
        }
    )

    coordinator.start()
    coordinator.allowNextLaunch(path: "/Applications/Notes.app")
    monitor.emit(path: "/Applications/Notes.app")
    Thread.sleep(forTimeInterval: 0.02)
    monitor.emit(path: "/Applications/Notes.app")
    coordinator.stop()

    #expect(decisions.values.count == 2)
    #expect(decisions.values[0].1 == .allowed)
    #expect(decisions.values[1].1 == .requiresAuthentication)
}

@Test("密码错误等待时间逐步增加")
func passwordAttemptThrottleBacksOff() {
    var throttle = PasswordAttemptThrottle()

    #expect(throttle.registerFailure() == 1)
    #expect(throttle.registerFailure() == 2)
    #expect(throttle.registerFailure() == 4)
    #expect(throttle.registerFailure() == 8)
    #expect(throttle.registerFailure() == 8)
}

@Test("应用启动监听器会转发应用路径并支持停止")
func workspaceLaunchMonitorForwardsPathsAndStops() {
    let notificationCenter = NotificationCenter()
    let monitor = WorkspaceApplicationLaunchMonitor(
        notificationCenter: notificationCenter,
        applicationPathProvider: { _ in "/Applications/Notes.app" }
    )
    let capturedPaths = CapturedPaths()

    monitor.start { path in
        capturedPaths.values.append(path)
    }
    notificationCenter.post(name: NSWorkspace.didLaunchApplicationNotification, object: nil)
    #expect(capturedPaths.values == ["/Applications/Notes.app"])

    notificationCenter.post(name: NSWorkspace.didActivateApplicationNotification, object: nil)
    #expect(capturedPaths.values == ["/Applications/Notes.app"])

    monitor.stop()
    notificationCenter.post(name: NSWorkspace.didLaunchApplicationNotification, object: nil)
    #expect(capturedPaths.values == ["/Applications/Notes.app"])
}

@Test("保护协调器会为受保护和未保护应用返回不同结果")
func protectionCoordinatorRoutesLaunchDecisions() throws {
    let monitor = FakeLaunchMonitor()
    let store = FixedProtectedAppStore(
        apps: [ProtectedApp(path: "/Applications/Notes.app")]
    )
    let decisions = LaunchDecisions()
    let coordinator = AppProtectionCoordinator(
        monitor: monitor,
        store: store,
        onDecision: { path, decision in
            decisions.values.append((path, decision))
        }
    )

    coordinator.start()
    monitor.emit(path: "/Applications/Notes.app")
    monitor.emit(path: "/Applications/Calculator.app")
    coordinator.stop()

    #expect(decisions.values.count == 2)
    #expect(decisions.values[0].1 == .requiresAuthentication)
    #expect(decisions.values[1].1 == .allowed)
}

@Test("认证后的应用在终止前不会重复要求认证")
func protectionCoordinatorKeepsApplicationUnlockedUntilTermination() throws {
    let monitor = FakeLaunchMonitor()
    let store = FixedProtectedAppStore(
        apps: [ProtectedApp(path: "/Applications/Notes.app")]
    )
    let decisions = LaunchDecisions()
    let coordinator = AppProtectionCoordinator(
        monitor: monitor,
        store: store,
        notificationCenter: NotificationCenter(),
        onDecision: { path, decision in
            decisions.values.append((path, decision))
        }
    )

    coordinator.start()
    coordinator.allowNextLaunch(path: "/Applications/Notes.app")
    monitor.emit(path: "/Applications/Notes.app")
    monitor.emit(path: "/Applications/Notes.app")
    coordinator.stop()

    #expect(decisions.values.count == 2)
    #expect(decisions.values[0].0 == "/Applications/Notes.app")
    #expect(decisions.values[0].1 == .allowed)
    #expect(decisions.values[1].0 == "/Applications/Notes.app")
    #expect(decisions.values[1].1 == .allowed)
}

private final class FakeLaunchMonitor: ApplicationLaunchMonitoring, @unchecked Sendable {
    private var handler: (@Sendable (String) -> Void)?

    func start(handler: @escaping @Sendable (String) -> Void) {
        self.handler = handler
    }

    func stop() {
        handler = nil
    }

    func emit(path: String) {
        handler?(path)
    }
}

private final class FixedProtectedAppStore: ProtectedAppStore, @unchecked Sendable {
    let apps: [ProtectedApp]

    init(apps: [ProtectedApp]) {
        self.apps = apps
    }

    func load() throws -> [ProtectedApp] {
        apps
    }

    func save(_ apps: [ProtectedApp]) throws {}
}

private final class LaunchDecisions: @unchecked Sendable {
    var values: [(String, AppLaunchDecision)] = []
}

private final class CapturedPaths: @unchecked Sendable {
    var values: [String] = []
}

private final class InMemorySecretStore: SecretStore {
    private(set) var savedData: Data?

    func read() throws -> Data? {
        savedData
    }

    func save(_ data: Data) throws {
        savedData = data
    }

    func delete() throws {
        savedData = nil
    }
}
