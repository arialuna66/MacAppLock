import AppKit
import SwiftUI

struct PermissionGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("需要辅助功能权限", systemImage: "hand.raised.fill")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            Text("为了更可靠地识别受保护应用的启动和切换，建议在系统设置中允许 Mac App Lock 使用辅助功能。")
                .fixedSize(horizontal: false, vertical: true)
            Text("系统设置 → 隐私与安全性 → 辅助功能 → Mac App Lock")
                .foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("稍后设置") {
                    dismiss()
                }
                Button("打开系统设置") {
                    openAccessibilitySettings()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    private func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
