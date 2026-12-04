import AppKit
import Foundation

protocol ApplicationLaunchMonitoring {
    func start(handler: @escaping @Sendable (String) -> Void)
    func stop()
}

final class WorkspaceApplicationLaunchMonitor: ApplicationLaunchMonitoring, @unchecked Sendable {
    typealias ApplicationPathProvider = @Sendable (Notification) -> String?

    private let notificationCenter: NotificationCenter
    private let workspace: NSWorkspace
    private let applicationPathProvider: ApplicationPathProvider
    private var observers: [NSObjectProtocol] = []
    private var lastForwardedAt: [String: Date] = [:]
    private var knownRunningPaths = Set<String>()
    private var lastFrontmostPath: String?
    private var pollTimer: DispatchSourceTimer?

    init(
        notificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        workspace: NSWorkspace = .shared,
        applicationPathProvider: @escaping ApplicationPathProvider = WorkspaceApplicationLaunchMonitor.defaultApplicationPathProvider
    ) {
        self.notificationCenter = notificationCenter
        self.workspace = workspace
        self.applicationPathProvider = applicationPathProvider
    }

    func start(handler: @escaping @Sendable (String) -> Void) {
        stop()
        let names = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didActivateApplicationNotification
        ]
        observers = names.map { name in
            notificationCenter.addObserver(
                forName: name,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                self?.forward(notification, handler: handler)
            }
        }
        knownRunningPaths = Set(workspace.runningApplications.compactMap {
            $0.bundleURL?.standardizedFileURL.path
        })
        lastFrontmostPath = workspace.frontmostApplication?.bundleURL?.standardizedFileURL.path
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .utility))
        timer.schedule(deadline: .now() + 0.5, repeating: 0.5)
        timer.setEventHandler { [weak self] in
            self?.pollRunningApplications(handler: handler)
        }
        timer.resume()
        pollTimer = timer
    }

    func stop() {
        for observer in observers {
            notificationCenter.removeObserver(observer)
        }
        observers.removeAll()
        lastForwardedAt.removeAll()
        pollTimer?.cancel()
        pollTimer = nil
        knownRunningPaths.removeAll()
        lastFrontmostPath = nil
    }

    deinit {
        stop()
    }

    private static func defaultApplicationPathProvider(_ notification: Notification) -> String? {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return nil
        }
        return application.bundleURL?.standardizedFileURL.path
    }

    private func forward(
        _ notification: Notification,
        handler: @escaping @Sendable (String) -> Void
    ) {
        guard let path = applicationPathProvider(notification) else {
            return
        }

        forwardPath(path, handler: handler)
    }

    private func forwardPath(
        _ path: String,
        handler: @escaping @Sendable (String) -> Void
    ) {
        let now = Date()
        if let previous = lastForwardedAt[path], now.timeIntervalSince(previous) < 1 {
            return
        }
        lastForwardedAt[path] = now
        handler(path)
    }

    private func pollRunningApplications(
        handler: @escaping @Sendable (String) -> Void
    ) {
        let runningPaths = Set(workspace.runningApplications.compactMap {
            $0.bundleURL?.standardizedFileURL.path
        })
        let newlyRunningPaths = runningPaths.subtracting(knownRunningPaths)
        knownRunningPaths = runningPaths
        for path in newlyRunningPaths {
            forwardPath(path, handler: handler)
        }

        let frontmostPath = workspace.frontmostApplication?.bundleURL?.standardizedFileURL.path
        if frontmostPath != lastFrontmostPath {
            lastFrontmostPath = frontmostPath
            if let frontmostPath {
                forwardPath(frontmostPath, handler: handler)
            }
        }
    }
}
