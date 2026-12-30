import AppKit
import SwiftUI

@MainActor
final class AuthenticationWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var onUserClose: (() -> Void)?
    private var sessionID: UUID?

    func bringForward() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func show(
        appPath: String,
        action: String = "解锁",
        passwordService: PasswordService,
        onAuthenticated: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        close()
        let sessionID = UUID()
        self.sessionID = sessionID
        onUserClose = onCancel

        let contentView = AuthenticationPromptView(
            appPath: appPath,
            action: action,
            passwordService: passwordService,
            biometricService: BiometricAuthenticationService(),
            onAuthenticated: { [weak self] in guard self?.sessionID == sessionID else { return }; onAuthenticated() },
            onCancel: { [weak self] in guard self?.sessionID == sessionID else { return }; onCancel() }
        )
        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.delegate = self
        window.title = action
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }

    func close() {
        onUserClose = nil
        sessionID = nil
        window?.orderOut(nil)
        window?.close()
        window = nil
    }

    func windowWillClose(_ notification: Notification) {
        guard notification.object as? NSWindow === window else { return }
        window = nil
        sessionID = nil
        let handler = onUserClose
        onUserClose = nil
        handler?()
    }
}
