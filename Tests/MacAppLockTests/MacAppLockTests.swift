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
