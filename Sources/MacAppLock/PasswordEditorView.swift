import SwiftUI

struct PasswordEditorView: View {
    let service: PasswordService
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var hasExistingPassword = false
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmation = ""
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(hasExistingPassword ? "修改密码" : "设置密码")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)

            Form {
                if hasExistingPassword {
                    SecureField("当前密码", text: $currentPassword)
                }
                SecureField("新密码", text: $newPassword)
                SecureField("确认新密码", text: $confirmation)
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.callout)
            }

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .accessibilityLabel("取消密码设置")
                Button("保存") {
                    savePassword()
                }
                .keyboardShortcut(.defaultAction)
                .accessibilityLabel("保存密码")
            }
        }
        .padding(24)
        .frame(width: 380, height: hasExistingPassword ? 270 : 230)
        .onAppear(perform: loadPasswordState)
    }

    private func loadPasswordState() {
        do {
            hasExistingPassword = try service.hasPassword()
        } catch {
            errorMessage = userFacingDescription(for: error)
        }
    }

    private func savePassword() {
        guard !newPassword.isEmpty else {
            errorMessage = "请输入新密码。"
            return
        }
        guard newPassword == confirmation else {
            errorMessage = "两次输入的新密码不一致。"
            return
        }

        do {
            if hasExistingPassword {
                let currentPasswordIsCorrect = try service.verify(currentPassword)
                guard currentPasswordIsCorrect else {
                    errorMessage = "当前密码不正确。"
                    return
                }
            }

            try service.setPassword(newPassword)
            onSaved()
            dismiss()
        } catch {
            errorMessage = userFacingDescription(for: error)
        }
    }

    private func userFacingDescription(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription {
            return description
        }
        return "操作失败，请稍后重试。"
    }
}
