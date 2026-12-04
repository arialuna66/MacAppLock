import SwiftUI

struct AuthenticationPromptView: View {
    let appPath: String
    let passwordService: PasswordService
    let biometricService: BiometricAuthenticationService
    let onAuthenticated: () -> Void
    let onCancel: () -> Void

    @State private var password = ""
    @State private var message: String?
    @State private var isAuthenticating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("需要解锁", systemImage: "lock.fill")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            Text(appName)
                .font(.headline)
            Text("使用 Touch ID，或输入 App Lock 密码继续。")
                .foregroundStyle(.secondary)

            if let message {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.callout)
            }

            SecureField("App Lock 密码", text: $password)
                .textFieldStyle(.roundedBorder)

            HStack {
                Button("取消") {
                    onCancel()
                }
                .accessibilityLabel("取消解锁")

                Spacer()

                if biometricService.canUseBiometrics() {
                    Button {
                        authenticateWithTouchID()
                    } label: {
                        Label("使用 Touch ID", systemImage: "touchid")
                    }
                    .disabled(isAuthenticating)
                }

                Button("解锁") {
                    verifyPassword()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 420, height: 250)
        .onAppear(perform: authenticateWithTouchID)
    }

    private var appName: String {
        URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    private func authenticateWithTouchID() {
        guard !isAuthenticating else {
            return
        }

        isAuthenticating = true
        Task { @MainActor in
            let success = await biometricService.authenticate()
            isAuthenticating = false
            if success {
                onAuthenticated()
            } else {
                message = "Touch ID 未完成，请输入 App Lock 密码。"
            }
        }
    }

    private func verifyPassword() {
        do {
            if try passwordService.verify(password) {
                onAuthenticated()
            } else {
                message = "密码不正确。"
            }
        } catch {
            message = "验证失败，请稍后重试。"
        }
    }
}
