import AppKit
import Foundation

final class AppProtectionCoordinator: @unchecked Sendable {
    private let monitor: ApplicationLaunchMonitoring
    private let store: ProtectedAppStore
    private let notificationCenter: NotificationCenter
    private let onDecision: @Sendable (String, AppLaunchDecision) -> Void
    private let onError: @Sendable (Error) -> Void
    private let unlockedPathsLock = NSLock()
    private var terminationObserver: NSObjectProtocol?
    private var unlockedPaths = Set<String>()

    init(
        monitor: ApplicationLaunchMonitoring,
        store: ProtectedAppStore,
        notificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        onDecision: @escaping @Sendable (String, AppLaunchDecision) -> Void,
        onError: @escaping @Sendable (Error) -> Void = { _ in }
    ) {
        self.monitor = monitor
        self.store = store
        self.notificationCenter = notificationCenter
        self.onDecision = onDecision
        self.onError = onError
    }

    func start() {
        monitor.start { [weak self] path in
            self?.handleLaunch(path: path)
        }
        terminationObserver = notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let path = application.bundleURL?.standardizedFileURL.path else {
                return
            }
            self?.removeUnlockedPath(path)
        }
    }

    func stop() {
        monitor.stop()
        if let terminationObserver {
            notificationCenter.removeObserver(terminationObserver)
            self.terminationObserver = nil
        }
    }

    deinit {
        stop()
    }

    func allowNextLaunch(path: String) {
        let normalizedPath = normalizedPath(path)
        unlockedPathsLock.lock()
        unlockedPaths.insert(normalizedPath)
        unlockedPathsLock.unlock()
    }

    private func handleLaunch(path: String) {
        let normalizedPath = normalizedPath(path)
        unlockedPathsLock.lock()
        let isUnlocked = unlockedPaths.contains(normalizedPath)
        unlockedPathsLock.unlock()
        if isUnlocked {
            onDecision(path, .allowed)
            return
        }

        do {
            let evaluator = AppLaunchEvaluator(protectedApps: try store.load())
            onDecision(path, try evaluator.decision(for: path))
        } catch {
            onError(error)
        }
    }

    private func normalizedPath(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.path
    }

    private func removeUnlockedPath(_ path: String) {
        unlockedPathsLock.lock()
        unlockedPaths.remove(normalizedPath(path))
        unlockedPathsLock.unlock()
    }
}
