import SwiftUI
import UniformTypeIdentifiers
import AppKit

@main
struct MacAppLockApp: App {
    @StateObject private var runtime: AppRuntime

    init() {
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
    private let store = UserDefaultsProtectedAppStore()
    private let passwordService = PasswordService()

    @State private var protectedApps: [ProtectedApp] = []
    @State private var hasPassword = false
    @State private var isShowingFileImporter = false
    @State private var isShowingPasswordEditor = false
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
            }
        }
        .frame(minWidth: 480, minHeight: 320)
        .onAppear(perform: loadState)
        .sheet(isPresented: $isShowingPasswordEditor) {
            PasswordEditorView(service: passwordService) {
                loadPasswordState()
            }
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
    }

    private func loadPasswordState() {
        do {
            hasPassword = try passwordService.hasPassword()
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
