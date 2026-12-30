import SwiftUI
import ServiceManagement

struct GeneralSettingsView: View {
    @EnvironmentObject private var runtime: AppRuntime

    private func binding<Value>(_ key: WritableKeyPath<AppLockSettings, Value>) -> Binding<Value> {
        Binding(get: { runtime.settings[keyPath: key] }, set: { newValue in
            var settings = runtime.settings
            settings[keyPath: key] = newValue
            runtime.updateSettings(settings)
        })
    }

    var body: some View {
        Form {
            Section("列表外观") {
                Picker("显示内容", selection: binding(\.listStyle)) {
                    ForEach(ListStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Stepper("列表字号  \(runtime.settings.fontSize) pt", value: binding(\.fontSize), in: 12...22)
                    .font(.system(size: CGFloat(runtime.settings.fontSize)))
            }
            Section("后台与快捷键") {
                Toggle("显示菜单栏图标", isOn: binding(\.showMenuIcon))
                    .disabled(runtime.shortcutWarning != nil)
                LabeledContent("显示或隐藏窗口", value: "⌃ ⌥ ⌘ L")
                LabeledContent("暂停或恢复保护", value: "⌃ ⌥ ⌘ P")
                Text("关闭窗口后仍会继续保护。隐藏图标后，也可以在访达中再次打开应用。")
                    .foregroundStyle(.secondary)
                Button("退出 Mac App Lock…") { runtime.requestQuit() }
            }
            Section("登录启动") {
                // Avoid a Swift 6.2 Intel IRGen crash when passing the actor-isolated method directly.
                Picker("登录 Mac 时", selection: Binding<LoginMode>(
                    get: { runtime.loginMode },
                    set: { mode in runtime.changeLogin(mode) }
                )) {
                    ForEach(LoginMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                if runtime.loginMode == .confirm {
                    Text("每次启动应用锁时都要验证。验证前或取消后，保护处于等待状态。")
                }
                if LaunchAtLoginService.needsApproval {
                    Button("在系统设置中批准登录项") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
            Section("锁定策略") {
                Picker("认证有效期", selection: binding(\.unlockDuration)) {
                    ForEach(UnlockDuration.allCases) { Text($0.title).tag($0) }
                }
                Toggle("睡眠或会话切换超过 5 分钟后重新验证", isOn: binding(\.lockAfterSystemSleep))
                Text("认证有效时，退出受保护应用后 5 分钟内可免密重入。移除保护始终需要重新验证。")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            runtime.refreshLogin()
        }
    }
}
