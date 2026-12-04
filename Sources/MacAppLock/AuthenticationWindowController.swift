import AppKit
import SwiftUI

@MainActor
final class AuthenticationWindowController {
    private var window: NSWindow?

    func show(
        appPath: String,
        passwordService: PasswordService,
        onAuthenticated: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        close()

        let contentView = AuthenticationPromptView(
            appPath: appPath,
            passwordService: passwordService,
            biometricService: BiometricAuthenticationService(),
            onAuthenticated: onAuthenticated,
            onCancel: onCancel
        )
        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "需要解锁"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }

    func close() {
        window?.orderOut(nil)
        window?.close()
        window = nil
    }
}
