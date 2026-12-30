import AppKit
import SwiftUI

@MainActor
final class AppRuntime: ObservableObject {
    let passwordService: PasswordService

    enum State: String {
        case active = "保护中"
        case paused = "保护已暂停"
        case waiting = "等待验证后开启保护"
    }

    @Published private(set) var state: State = .paused
    @Published private(set) var settings: AppLockSettings
    @Published private(set) var apps: [ProtectedApp] = []
    @Published private(set) var loginMode: LoginMode = .off
    @Published var message: String?
    @Published var shortcutWarning: String?
    var refreshMenu: (() -> Void)?
    var showManagementWindow: (() -> Void)?

    private var coordinator: AppProtectionCoordinator?
    private let settingsStore = UserDefaultsAppLockSettingsStore()
    private let store: ProtectedAppStore
    private let authenticationWindowController: AuthenticationWindowController
    private var authenticationQueue = PendingAuthenticationQueue()
    private var authenticating = false
    private var pendingPath: String?

    init(store: ProtectedAppStore = UserDefaultsProtectedAppStore(),
         passwordService: PasswordService = PasswordService(),
         controller: AuthenticationWindowController = AuthenticationWindowController()) {
        self.store = store
        self.passwordService = passwordService
        self.authenticationWindowController = controller
        settings = (try? settingsStore.load()) ?? .default
        refreshLogin()
        do { apps = try store.load() } catch { message = "无法读取保护列表。" }
    }

    func refreshLogin() {
        loginMode = LaunchAtLoginService.registered ? (settings.confirmStart ? .confirm : .automatic) : .off
    }

    func start() {
        start(mode: loginMode)
    }

    func start(mode: LoginMode) {
        if mode == .confirm {
            state = .waiting
            toggleProtection()
        } else {
            resume()
        }
    }

    private func resume() {
        guard coordinator == nil else { return }
        let coordinator = AppProtectionCoordinator(
            monitor: WorkspaceApplicationLaunchMonitor(),
            store: store,
            unlockDuration: settings.unlockDuration.interval,
            lockAfterSystemSleep: settings.lockAfterSystemSleep,
            reentryGraceDuration: 300,
            onDecision: { [weak self] path, decision in
                Task { @MainActor in
                    self?.handle(path: path, decision: decision)
                }
            }
        )
        self.coordinator = coordinator
        coordinator.start()
        state = .active
        refreshMenu?()
    }

    func toggleProtection() {
        switch state {
        case .active:
            authorize("暂停保护", subject: "暂停期间，打开应用无需验证。") {
                self.coordinator?.stop()
                self.coordinator = nil
                self.authenticationQueue = PendingAuthenticationQueue()
                self.state = .paused
                self.refreshMenu?()
            }
        case .waiting:
            authorize("开启保护", subject: "取消后将暂不开启保护。") { self.resume() }
        case .paused:
            resume()
        }
    }

    func requestQuit() {
        authorize("退出应用锁", subject: "退出后将停止保护。") { NSApp.terminate(nil) }
    }

    func updateSettings(_ value: AppLockSettings) {
        do {
            try settingsStore.save(value)
            settings = value
            coordinator?.updateUnlockDuration(value.unlockDuration.interval)
            coordinator?.updateLockAfterSystemSleep(value.lockAfterSystemSleep)
            refreshMenu?()
        } catch {
            message = "无法保存设置。"
        }
    }

    func changeLogin(_ mode: LoginMode) {
        guard mode != loginMode else { return }
        authorize("更改登录启动方式", subject: mode.rawValue) {
            do {
                try LaunchAtLoginService.setEnabled(mode != .off)
                var value = self.settings
                value.confirmStart = mode == .confirm
                self.updateSettings(value)
            } catch {
                self.message = "无法更改登录项，请从“应用程序”文件夹启动后重试。"
            }
            self.refreshLogin()
        }
    }

    func add(_ url: URL) {
        guard let id = Bundle(url: url)?.bundleIdentifier,
              id != Bundle.main.bundleIdentifier, id != "com.example.MacAppLock" else {
            message = "请选择其他有效的应用程序。"
            return
        }
        do {
            let list = try ProtectedAppList(store: store)
            try list.add(path: url.path)
            apps = list.apps
        } catch { message = error.localizedDescription }
    }

    func requestRemoval(_ app: ProtectedApp) {
        authorize("移除保护", subject: app.path) {
            do {
                let list = try ProtectedAppList(store: self.store)
                guard list.apps.contains(app) else { return }
                try list.remove(path: app.path)
                self.apps = list.apps
                self.coordinator?.lock(path: app.path)
            } catch { self.message = error.localizedDescription }
        }
    }

    // A single active prompt binds the result to its original operation and target.
    private func authorize(_ action: String, subject: String, completion: @escaping () -> Void) {
        guard !authenticating else {
            authenticationWindowController.bringForward()
            return
        }
        authenticating = true
        authenticationWindowController.show(
            appPath: subject, action: action, passwordService: passwordService,
            onAuthenticated: { [weak self] in
                completion()
                self?.finishAuthentication()
            },
            onCancel: { [weak self] in
                self?.finishAuthentication()
                if self?.state == .waiting { self?.showManagementWindow?() }
            }
        )
    }

    private func handle(path: String, decision: AppLaunchDecision) {
        guard state == .active, decision == .requiresAuthentication,
              (try? AppLaunchEvaluator(protectedApps: apps).decision(for: path)) == .requiresAuthentication else { return }
        terminateRunningApplication(at: path)
        if authenticating {
            authenticationQueue.enqueue(path, current: pendingPath)
            return
        }
        presentAuthentication(for: path)
    }

    private func presentAuthentication(for path: String) {
        pendingPath = path
        authorize("解锁", subject: path) {
            self.coordinator?.allowNextLaunch(path: path)
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        }
    }

    private func finishAuthentication() {
        authenticationWindowController.close()
        authenticating = false
        pendingPath = nil
        while let next = authenticationQueue.dequeue() {
            if (try? AppLaunchEvaluator(protectedApps: apps).decision(for: next)) == .requiresAuthentication {
                presentAuthentication(for: next)
                break
            }
        }
    }

    private func terminateRunningApplication(at path: String) {
        guard let application = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleURL?.standardizedFileURL.path == URL(fileURLWithPath: path).standardizedFileURL.path
        }) else {
            return
        }
        let terminated = application.terminate()
        if !terminated {
            application.forceTerminate()
        }
    }
}

struct PendingAuthenticationQueue {
    private var waiting: [String] = []

    mutating func enqueue(_ path: String, current: String?) {
        guard path != current, !waiting.contains(path) else { return }
        waiting.append(path)
    }

    mutating func dequeue() -> String? {
        guard !waiting.isEmpty else { return nil }
        return waiting.removeFirst()
    }
}
