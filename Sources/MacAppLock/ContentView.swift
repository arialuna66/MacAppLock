import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var runtime: AppRuntime
    @State private var selected: String?
    @State private var importing = false
    @State private var editingPassword = false
    @State private var showSettings = false
    @State private var guide = false
    @AppStorage("MacAppLock.permissionGuideShown") private var guideShown = false

    private var selection: ProtectedApp? { runtime.apps.first { $0.id == selected } }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Circle().fill(runtime.state == .active ? Color.green : Color.orange).frame(width: 9, height: 9)
                Text(runtime.state.rawValue).fontWeight(.medium)
                Spacer()
                Button(runtime.state == .active ? "暂停保护…" : "开启保护") { runtime.toggleProtection() }
                Button { showSettings.toggle() } label: {
                    Label(showSettings ? "返回列表" : "通用设置", systemImage: showSettings ? "list.bullet" : "gearshape")
                }
            }.padding()
            Divider()
            if let warning = runtime.shortcutWarning {
                Text(warning).foregroundStyle(.orange).font(.callout).padding(8)
            }
            if showSettings {
                GeneralSettingsView()
            } else {
                appList
            }
        }
        .frame(minWidth: 580, minHeight: 410)
        .onAppear {
            if !guideShown && SystemAccessibilityPermissionChecker().status() == .missing { guide = true }
        }
        .sheet(isPresented: $guide, onDismiss: { guideShown = true }) { PermissionGuideView() }
        .sheet(isPresented: $editingPassword) { PasswordEditorView(service: runtime.passwordService) {} }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.application]) { result in
            switch result {
            case .success(let url): runtime.add(url)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { runtime.message = error.localizedDescription }
            }
        }
        .alert("Mac App Lock", isPresented: Binding(get: { runtime.message != nil },
            set: { if !$0 { runtime.message = nil } })) {
            Button("确定") { runtime.message = nil }
        } message: { Text(runtime.message ?? "") }
    }

    private var appList: some View {
        VStack(spacing: 0) {
            List(selection: $selected) {
                ForEach(runtime.apps) { app in
                    AppRow(app: app, settings: runtime.settings)
                        .tag(app.id)
                        .contextMenu {
                            Button("移除保护…") { runtime.requestRemoval(app) }
                        }
                }
            }
            .overlay {
                if runtime.apps.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield").font(.system(size: 44)).foregroundStyle(.secondary)
                        Text("还没有受保护的应用").font(.title3)
                        Button("添加应用") { importing = true }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .onDeleteCommand { if let selection { runtime.requestRemoval(selection) } }
            Divider()
            HStack {
                Button { importing = true } label: { Label("添加应用", systemImage: "plus") }
                Button {
                    if let selection { runtime.requestRemoval(selection) }
                } label: { Label("移除保护…", systemImage: "trash") }
                .disabled(selection == nil)
                Spacer()
                Button("设置或修改密码…") { editingPassword = true }
            }.padding()
        }
    }
}

private struct AppRow: View {
    let app: ProtectedApp
    let settings: AppLockSettings

    var body: some View {
        let name = FileManager.default.displayName(atPath: app.path)
        let size = CGFloat(settings.fontSize)
        HStack(spacing: 12) {
            if settings.listStyle == .icon || settings.listStyle == .iconAndName {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                    .resizable().frame(width: size * 2, height: size * 2)
            }
            if settings.listStyle != .icon {
                Text(settings.listStyle == .path ? app.path : name)
                    .font(.system(size: size)).lineLimit(1).truncationMode(.middle)
            }
            Spacer()
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .help(app.path)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name + " " + app.path)
    }
}
