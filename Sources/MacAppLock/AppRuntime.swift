import AppKit
import SwiftUI

@MainActor
final class AppRuntime: ObservableObject {
    let passwordService = PasswordService()

    @Published var pendingPath: String?
    @Published var isShowingAuthentication = false
    @Published var launchAtLogin: Bool
    @Published var launchAtLoginMessage: String?

    private var coordinator: AppProtectionCoordinator?
    private let authenticationWindowController = AuthenticationWindowController()

    init() {
        launchAtLogin = LaunchAtLoginService.isEnabled
        coordinator = nil
        let monitor = WorkspaceApplicationLaunchMonitor()
        let store = UserDefaultsProtectedAppStore()
        let coordinator = AppProtectionCoordinator(
            monitor: monitor,
            store: store,
            onDecision: { [weak self] path, decision in
                Task { @MainActor in
                    self?.handle(path: path, decision: decision)
                }
            }
        )
        self.coordinator = coordinator
        coordinator.start()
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

        pendingPath = path
        isShowingAuthentication = true
        authenticationWindowController.show(
            appPath: path,
            passwordService: passwordService,
            onAuthenticated: authenticatePendingApplication,
            onCancel: cancelAuthentication
        )
        terminateRunningApplication(at: path)
    }

    private func finishAuthentication() {
        authenticationWindowController.close()
        pendingPath = nil
        isShowingAuthentication = false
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
