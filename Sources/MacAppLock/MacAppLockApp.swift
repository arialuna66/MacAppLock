import SwiftUI
import UniformTypeIdentifiers
import AppKit

@main
struct MacAppLockApp: App {
    @StateObject private var runtime: AppRuntime

    init() {
        // Run as a menu-bar utility. The app still presents normal settings and
        // authentication windows when opened from the menu bar.
        NSApplication.shared.setActivationPolicy(.accessory)
        _runtime = StateObject(wrappedValue: AppRuntime())
    }

    var body: some Scene {
        WindowGroup("Mac App Lock", id: "main") {
            ContentView()
                .environmentObject(runtime)
        }
        MenuBarExtra("Mac App Lock", systemImage: "lock.shield") {
            MenuBarStatusView()
                .environmentObject(runtime)
        }
    }
}

struct MenuBarStatusView: View {
    @Environment(\.openWindow) private var openWindow
    @EnvironmentObject private var runtime: AppRuntime

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("后台监听已启动", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Button("打开 Mac App Lock") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            }
            Toggle("登录后自动启动", isOn: Binding(
                get: { runtime.launchAtLogin },
                set: { runtime.setLaunchAtLogin($0) }
            ))
            if let launchAtLoginMessage = runtime.launchAtLoginMessage {
                Text(launchAtLoginMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
            Button("退出 Mac App Lock") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(12)
    }
}

struct ContentView: View {
    @EnvironmentObject private var runtime: AppRuntime
    private let store = UserDefaultsProtectedAppStore()

    @State private var protectedApps: [ProtectedApp] = []
    @State private var hasPassword = false
    @State private var isShowingFileImporter = false
    @State private var isShowingPasswordEditor = false
    @State private var isShowingSettings = false
    @State private var isShowingPermissionGuide = false
    @AppStorage("MacAppLock.permissionGuideShown") private var permissionGuideShown = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if protectedApps.isEmpty {
                    emptyState
                } else {
                    protectedAppList
                }
            }
            .navigationTitle("Mac App Lock")
            .toolbar {
                ToolbarItem {
                    Button {
                        isShowingFileImporter = true
                    } label: {
                        Label("添加应用", systemImage: "plus")
                    }
                    .accessibilityLabel("添加受保护应用")
                    .accessibilityHint("选择一个 .app 文件加入保护列表")
                }
                ToolbarItem {
                    Button {
                        isShowingPasswordEditor = true
                    } label: {
                        Label(
                            hasPassword ? "修改密码" : "设置密码",
                            systemImage: hasPassword ? "key.fill" : "key"
                        )
                    }
                    .accessibilityLabel(hasPassword ? "修改密码" : "设置密码")
                }
                ToolbarItem {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Label("锁定设置", systemImage: "gearshape")
                    }
                    .accessibilityLabel("锁定设置")
                }
            }
        }
        .frame(minWidth: 480, minHeight: 320)
        .onAppear(perform: loadState)
        .sheet(isPresented: $isShowingPasswordEditor) {
            PasswordEditorView(service: runtime.passwordService) {
                loadPasswordState()
            }
        }
        .sheet(isPresented: $isShowingSettings) {
            LockSettingsView(settings: runtime.settings) { newSettings in
                runtime.updateSettings(newSettings)
            }
        }
        .sheet(isPresented: $isShowingPermissionGuide, onDismiss: {
            permissionGuideShown = true
        }) {
            PermissionGuideView()
        }
        .fileImporter(
            isPresented: $isShowingFileImporter,
            allowedContentTypes: [.application],
            allowsMultipleSelection: false,
            onCompletion: handleFileImport
        )
        .alert("无法更新应用列表", isPresented: errorAlertIsPresented) {
            Button("确定", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "未知错误")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.shield")
                .font(.system(size: 48))
            Text("还没有受保护的应用")
                .font(.title3)
            Text("点击右上角的添加按钮，选择需要保护的 .app 文件。")
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("受保护应用列表为空")
    }

    private var protectedAppList: some View {
        List {
            ForEach(protectedApps) { app in
                Label {
                    Text(app.path)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } icon: {
                    Image(systemName: "app.dashed")
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("受保护应用，\(app.path)")
                .contextMenu { Button("移除保护") { if let index = protectedApps.firstIndex(where: { $0.path == app.path }) { removeApps(at: IndexSet(integer: index)) } } }
            }
            .onDelete(perform: removeApps)
        }
    }

    private var errorAlertIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private func loadApps() {
        do {
            protectedApps = try ProtectedAppList(store: store).apps
        } catch {
            errorMessage = errorDescription(for: error)
        }
    }

    private func loadState() {
        loadApps()
        loadPasswordState()
        if !permissionGuideShown,
           SystemAccessibilityPermissionChecker().status() == .missing {
            isShowingPermissionGuide = true
        }
    }

    private func loadPasswordState() {
        do {
            hasPassword = try runtime.passwordService.hasPassword()
        } catch {
            errorMessage = errorDescription(for: error)
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else {
            if case .failure(let error) = result {
                if !isUserCancellation(error) {
                    errorMessage = errorDescription(for: error)
                }
            }
            return
        }

        do {
            let list = try ProtectedAppList(store: store)
            _ = try list.add(path: url.path)
            protectedApps = list.apps
        } catch {
            errorMessage = errorDescription(for: error)
        }
    }

    private func removeApps(at offsets: IndexSet) {
        do {
            let list = try ProtectedAppList(store: store)
            for index in offsets {
                guard protectedApps.indices.contains(index) else {
                    continue
                }
                _ = try list.remove(path: protectedApps[index].path)
            }
            protectedApps = list.apps
        } catch {
            errorMessage = errorDescription(for: error)
        }
    }

    private func errorDescription(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription {
            return description
        }
        return "操作失败，请稍后重试。"
    }

    private func isUserCancellation(_ error: Error) -> Bool {
        (error as? CocoaError)?.code == .userCancelled
    }
}

struct LockSettingsView: View {
    let onSave: (AppLockSettings) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var unlockDuration: UnlockDuration
    @State private var lockAfterSystemSleep: Bool

    init(settings: AppLockSettings, onSave: @escaping (AppLockSettings) -> Void) {
        self.onSave = onSave
        _unlockDuration = State(initialValue: settings.unlockDuration)
        _lockAfterSystemSleep = State(initialValue: settings.lockAfterSystemSleep)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("锁定设置")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)

            Form {
                Picker("认证有效期", selection: $unlockDuration) {
                    ForEach(UnlockDuration.allCases) { duration in
                        Text(duration.title).tag(duration)
                    }
                }
                Toggle("锁屏或睡眠超过 5 分钟后重新验证", isOn: $lockAfterSystemSleep)
            }

            Text("认证仍有效时，退出受保护应用后 5 分钟内可免密重入。开启上项时，锁屏或睡眠后 5 分钟内可免密返回。手动锁定或退出 App Lock 会清除免密状态。")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                Button("保存") {
                    onSave(AppLockSettings(
                        unlockDuration: unlockDuration,
                        lockAfterSystemSleep: lockAfterSystemSleep
                    ))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 500, height: 260)
    }
}
