import SwiftUI
import AppKit
import Carbon

@main
struct MacAppLockApp: App {
    @NSApplicationDelegateAdaptor(UtilityDelegate.self) private var delegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class UtilityDelegate: NSObject, NSApplicationDelegate {
    private let runtime = AppRuntime()
    private var window: NSWindow?
    private var statusItem: NSStatusItem?
    private var shortcuts: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        registerShortcuts()
        runtime.showManagementWindow = { [weak self] in self?.showWindow() }
        runtime.refreshMenu = { [weak self] in self?.updateMenu() }
        if runtime.loginMode == .off || runtime.shortcutWarning != nil {
            showWindow()
        }
        runtime.start()
        updateMenu()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    @objc private func showWindow() {
        if window == nil {
            let controller = NSHostingController(rootView: ContentView().environmentObject(runtime))
            let panel = NSWindow(contentViewController: controller)
            panel.title = "Mac App Lock"
            panel.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            panel.isReleasedWhenClosed = false
            panel.setContentSize(NSSize(width: 650, height: 500))
            panel.center()
            window = panel
        }
        runtime.refreshLogin()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func toggleWindow() {
        if let window, window.isVisible, !window.isMiniaturized {
            window.orderOut(nil)
        } else {
            showWindow()
        }
    }

    @objc private func toggleProtection() { runtime.toggleProtection() }
    @objc private func quit() { runtime.requestQuit() }

    private func updateMenu() {
        guard runtime.settings.showMenuIcon || runtime.shortcutWarning != nil else {
            if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
            statusItem = nil
            return
        }
        let item = statusItem ?? NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        let active = runtime.state == .active
        item.button?.image = NSImage(systemSymbolName: active ? "lock.shield" : "pause.circle",
                                     accessibilityDescription: runtime.state.rawValue)
        let menu = NSMenu()
        menu.addItem(withTitle: runtime.state.rawValue, action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "打开 Mac App Lock", action: #selector(showWindow), keyEquivalent: "")
        menu.addItem(withTitle: active ? "暂停保护…" : "开启保护", action: #selector(toggleProtection), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 Mac App Lock…", action: #selector(quit), keyEquivalent: "")
        for entry in menu.items where entry.action != nil { entry.target = self }
        item.menu = menu
    }

    private func registerShortcuts() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context, let event else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &key)
            guard status == noErr, key.signature == 0x4D414C4B else { return OSStatus(eventNotHandledErr) }
            let delegate = Unmanaged<UtilityDelegate>.fromOpaque(context).takeUnretainedValue()
            let id = key.id
            MainActor.assumeIsolated {
                if id == 1 { delegate.toggleWindow() }
                if id == 2 { delegate.toggleProtection() }
            }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        if result == noErr {
            for (index, code) in [kVK_ANSI_L, kVK_ANSI_P].enumerated() {
                var ref: EventHotKeyRef?
                let id = EventHotKeyID(signature: 0x4D414C4B, id: UInt32(index + 1))
                let status = RegisterEventHotKey(UInt32(code), UInt32(controlKey | optionKey | cmdKey),
                                                 id, GetApplicationEventTarget(), 0, &ref)
                if status == noErr, let ref { shortcuts.append(ref) }
            }
        }
        if shortcuts.count != 2 {
            runtime.shortcutWarning = "部分快捷键无法注册，已保留菜单栏入口。请检查快捷键冲突。"
        }
    }
}
