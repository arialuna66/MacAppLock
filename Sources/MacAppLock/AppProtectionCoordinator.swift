import AppKit
import Foundation

final class AppProtectionCoordinator: @unchecked Sendable {
    private let monitor: ApplicationLaunchMonitoring
    private let store: ProtectedAppStore
    private let notificationCenter: NotificationCenter
    private let onDecision: @Sendable (String, AppLaunchDecision) -> Void
    private let onError: @Sendable (Error) -> Void
    private let unlockedPathsLock = NSLock()
    private var lockAfterSystemSleep: Bool
    private var observers: [NSObjectProtocol] = []
    private var systemSleepObservers: [NSObjectProtocol] = []
    private var unlockDuration: TimeInterval?
    private var unlockedPaths = [String: Date]()
    private var reentryDeadlines: [String: Date] = [:]
    private let reentryGraceDuration: TimeInterval

    init(
        monitor: ApplicationLaunchMonitoring,
        store: ProtectedAppStore,
        notificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        unlockDuration: TimeInterval? = nil,
        lockAfterSystemSleep: Bool = true,
        reentryGraceDuration: TimeInterval = 0,
        onDecision: @escaping @Sendable (String, AppLaunchDecision) -> Void,
        onError: @escaping @Sendable (Error) -> Void = { _ in }
    ) {
        self.monitor = monitor
        self.store = store
        self.notificationCenter = notificationCenter
        self.unlockDuration = unlockDuration
        self.lockAfterSystemSleep = lockAfterSystemSleep
        self.reentryGraceDuration = max(0, reentryGraceDuration)
        self.onDecision = onDecision
        self.onError = onError
    }

    func start() {
        stop()
        monitor.start { [weak self] path in
            self?.handleLaunch(path: path)
        }
        let terminationObserver = notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let path = application.bundleURL?.standardizedFileURL.path else {
                return
            }
            self?.applicationDidTerminate(path: path)
        }
        observers.append(terminationObserver)

        guard lockAfterSystemSleep else {
            return
        }

        installSystemSleepObservers()
    }

    func stop() {
        monitor.stop()
        for observer in observers {
            notificationCenter.removeObserver(observer)
        }
        observers.removeAll()
        removeSystemSleepObservers()
        lockAll()
    }

    deinit {
        stop()
    }

    func allowNextLaunch(path: String) {
        let normalizedPath = normalizedPath(path)
        unlockedPathsLock.lock()
        unlockedPaths[normalizedPath] = Date()
        reentryDeadlines.removeValue(forKey: normalizedPath)
        unlockedPathsLock.unlock()
    }

    func updateUnlockDuration(_ duration: TimeInterval?) {
        unlockedPathsLock.lock()
        unlockDuration = duration
        unlockedPathsLock.unlock()
    }

    func updateLockAfterSystemSleep(_ enabled: Bool) {
        lockAfterSystemSleep = enabled
        if enabled {
            installSystemSleepObservers()
        } else {
            removeSystemSleepObservers()
        }
    }

    func lock(path: String) {
        let key = normalizedPath(path)
        unlockedPathsLock.lock()
        unlockedPaths.removeValue(forKey: key)
        reentryDeadlines.removeValue(forKey: key)
        unlockedPathsLock.unlock()
    }

    func lockAll() {
        unlockedPathsLock.lock()
        unlockedPaths.removeAll()
        reentryDeadlines.removeAll()
        unlockedPathsLock.unlock()
    }

    private func handleLaunch(path: String) {
        let normalizedPath = normalizedPath(path)
        unlockedPathsLock.lock()
        let now = Date()
        let isUnlocked: Bool
        if let deadline = reentryDeadlines.removeValue(forKey: normalizedPath) {
            if now < deadline {
                unlockedPaths[normalizedPath] = now
                isUnlocked = true
            } else {
                unlockedPaths.removeValue(forKey: normalizedPath)
                isUnlocked = false
            }
        } else if let unlockedAt = unlockedPaths[normalizedPath] {
            if let duration = unlockDuration, now.timeIntervalSince(unlockedAt) >= duration {
                unlockedPaths.removeValue(forKey: normalizedPath)
                isUnlocked = false
            } else {
                isUnlocked = true
            }
        } else {
            isUnlocked = false
        }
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

    // Start a bounded, in-memory grace period without extending an existing one.
    func applicationDidTerminate(path: String) {
        unlockedPathsLock.lock()
        defer { unlockedPathsLock.unlock() }
        beginReentryGraceLocked(for: normalizedPath(path), now: Date())
    }

    private func beginReentryGraceForAll() {
        unlockedPathsLock.lock()
        defer { unlockedPathsLock.unlock() }
        let now = Date()
        for path in Array(unlockedPaths.keys) {
            beginReentryGraceLocked(for: path, now: now)
        }
    }

    private func beginReentryGraceLocked(for path: String, now: Date) {
        if let deadline = reentryDeadlines[path] {
            if now >= deadline {
                reentryDeadlines.removeValue(forKey: path)
                unlockedPaths.removeValue(forKey: path)
            }
            return
        }
        guard let unlockedAt = unlockedPaths[path] else { return }
        if let duration = unlockDuration, now.timeIntervalSince(unlockedAt) >= duration {
            unlockedPaths.removeValue(forKey: path)
            return
        }
        guard reentryGraceDuration > 0 else {
            unlockedPaths.removeValue(forKey: path)
            return
        }
        reentryDeadlines[path] = now.addingTimeInterval(reentryGraceDuration)
    }

    private func installSystemSleepObservers() {
        guard systemSleepObservers.isEmpty else {
            return
        }

        let resetNotifications = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification
        ]
        systemSleepObservers = resetNotifications.map { name in
            notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.beginReentryGraceForAll()
            }
        }
    }

    private func removeSystemSleepObservers() {
        for observer in systemSleepObservers {
            notificationCenter.removeObserver(observer)
        }
        systemSleepObservers.removeAll()
    }
}
