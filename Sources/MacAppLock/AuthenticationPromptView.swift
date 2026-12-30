import SwiftUI

struct AuthenticationPromptView: View {
    let appPath: String
    let action: String
    let passwordService: PasswordService
    let biometricService: BiometricAuthenticationService
    let onAuthenticated: () -> Void
    let onCancel: () -> Void

    @State private var password = ""
    @State private var message: String?
    @State private var isAuthenticating = false
    @State private var retrySecondsRemaining = 0
    @State private var throttle = PasswordAttemptThrottle()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(action, systemImage: "lock.fill")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            Text(appName)
                .font(.headline)
            Text(appPath.hasPrefix("/") ? appPath : "请验证身份以继续。")
                .lineLimit(2).truncationMode(.middle)
                .foregroundStyle(.secondary)

            if let message {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.callout)
            }

            if action == "移除保护" {
                Text("验证后将从保护列表中移除该应用，应用本身和文件都会保留。")
                    .font(.callout).foregroundStyle(.secondary)
            }
            if hasPassword {
                SecureField("App Lock 密码", text: $password)
                    .textFieldStyle(.roundedBorder)
            }

            HStack {
                Button("取消") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                if !hasPassword || biometricService.canUseBiometrics() {
                    Button {
                        authenticateWithTouchID()
                    } label: {
                        Label(hasPassword ? "使用 Touch ID" : "使用 Mac 身份验证", systemImage: "touchid")
                    }
                    .disabled(isAuthenticating)
                }

                if hasPassword {
                    Button(action, action: verifyPassword)
                        .keyboardShortcut(.defaultAction)
                        .disabled(retrySecondsRemaining > 0 || isAuthenticating)
                }
            }
        }
        .padding(24)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var hasPassword: Bool {
        (try? passwordService.hasPassword()) ?? true
    }

    private var appName: String {
        guard appPath.hasPrefix("/") else { return appPath }
        return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    private func authenticateWithTouchID() {
        guard !isAuthenticating else {
            return
        }

        isAuthenticating = true
        Task { @MainActor in
            let success = await biometricService.authenticate(reason: action + " · " + appName, useSystemPassword: !hasPassword)
            isAuthenticating = false
            if success {
                onAuthenticated()
            } else {
                message = hasPassword ? "Touch ID 未完成，请输入 App Lock 密码。" : "验证未完成，请重试。"
            }
        }
    }

    private func verifyPassword() {
        guard retrySecondsRemaining == 0 else {
            return
        }

        do {
            if try passwordService.verify(password) {
                throttle.reset()
                onAuthenticated()
            } else {
                let delay = throttle.registerFailure()
                retrySecondsRemaining = delay
                message = "密码不正确，\(delay) 秒后可以重试。"
                DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(delay)) {
                    retrySecondsRemaining = 0
                    message = "可以再次尝试。"
                }
            }
        } catch {
            message = "验证失败，请稍后重试。"
        }
    }
}
