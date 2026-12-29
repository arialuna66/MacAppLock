import AppKit
import SwiftUI

@MainActor
final class AppRuntime: ObservableObject {
    let passwordService = PasswordService()

    @Published var pendingPath: String?
    @Published var isShowingAuthentication = false
    @Published var launchAtLogin: Bool
    @Published var launchAtLoginMessage: String?
    @Published private(set) var settings: AppLockSettings
    @Published var settingsMessage: String?

    private var coordinator: AppProtectionCoordinator?
    private let settingsStore = UserDefaultsAppLockSettingsStore()
    private let authenticationWindowController = AuthenticationWindowController()
    private var authenticationQueue = PendingAuthenticationQueue()

    init() {
        launchAtLogin = LaunchAtLoginService.isEnabled
        settings = (try? settingsStore.load()) ?? .default
        coordinator = nil
        let monitor = WorkspaceApplicationLaunchMonitor()
        let store = UserDefaultsProtectedAppStore()
        let coordinator = AppProtectionCoordinator(
            monitor: monitor,
            store: store,
            unlockDuration: settings.unlockDuration.interval,
            lockAfterSystemSleep: settings.lockAfterSystemSleep,
            reentryGraceDuration: 5 * 60,
            onDecision: { [weak self] path, decision in
                Task { @MainActor in
                    self?.handle(path: path, decision: decision)
                }
            }
        )
        self.coordinator = coordinator
        coordinator.start()
    }

    func updateSettings(_ newSettings: AppLockSettings) {
        do {
            try settingsStore.save(newSettings)
            settings = newSettings
            coordinator?.updateUnlockDuration(newSettings.unlockDuration.interval)
            coordinator?.updateLockAfterSystemSleep(newSettings.lockAfterSystemSleep)
            settingsMessage = nil
        } catch {
            settingsMessage = "无法保存锁定设置。"
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAtLoginService.setEnabled(enabled)
            launchAtLogin = LaunchAtLoginService.isEnabled
            launchAtLoginMessage = nil
        } catch {
            launchAtLogin = LaunchAtLoginService.isEnabled
            launchAtLoginMessage = "无法更新登录启动设置。"
        }
    }

    func authenticatePendingApplication() {
        guard let pendingPath else {
            return
        }

        coordinator?.allowNextLaunch(path: pendingPath)
        NSWorkspace.shared.open(URL(fileURLWithPath: pendingPath))
        finishAuthentication()
    }

    func cancelAuthentication() {
        finishAuthentication()
    }

    private func handle(path: String, decision: AppLaunchDecision) {
        guard decision == .requiresAuthentication else {
            return
        }
        terminateRunningApplication(at: path)
        if pendingPath != nil {
            authenticationQueue.enqueue(path, current: pendingPath)
            return
        }
        presentAuthentication(for: path)
    }

    private func presentAuthentication(for path: String) {
        pendingPath = path
        isShowingAuthentication = true
        authenticationWindowController.show(
            appPath: path,
            passwordService: passwordService,
            onAuthenticated: authenticatePendingApplication,
            onCancel: cancelAuthentication
        )
    }

    private func finishAuthentication() {
        authenticationWindowController.close()
        pendingPath = nil
        isShowingAuthentication = false
        if let nextPath = authenticationQueue.dequeue() {
            presentAuthentication(for: nextPath)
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