# macOS 平台权限和拦截边界

[English version](PLATFORM_LIMITS.en.md)

## 当前实现能做什么

项目使用 `NSWorkspace.didLaunchApplicationNotification` 监听应用启动，并将应用路径交给 `AppProtectionCoordinator` 判断是否需要认证。该通知包含对应的 `NSRunningApplication`。Apple 文档说明，这个通知表示应用已经启动，而且后台应用或带有 `LSUIElement` 的应用不会发送这条通知。

项目必须使用 `NSWorkspace.shared.notificationCenter` 注册通知。普通的 `NotificationCenter.default` 不能替代它。

## 当前实现不能做什么

`NSWorkspace.willLaunchApplicationNotification` 是启动前通知，但 AppKit 没有提供通过这个通知取消第三方应用启动的接口。因此，当前协调器只能检测并返回认证判断，不能保证在应用显示窗口前阻止它。

## 辅助功能权限

`SystemAccessibilityPermissionChecker` 使用 `AXIsProcessTrusted()` 检查当前进程是否获得辅助功能权限。用户需要在“系统设置 → 隐私与安全性 → 辅助功能”中授权。

辅助功能权限可以让程序操作其他应用的可访问界面。它不等于系统级进程执行拦截权限，也不应被当作可靠的安全边界。

## 系统级拦截的后续评估

Apple 的 Endpoint Security 框架支持监控进程执行事件，并允许客户端授权待处理事件。使用它需要 `com.apple.developer.endpoint-security.client` entitlement，以及通过 System Extensions 安装和管理系统扩展。这超出当前 SwiftUI MVP 的范围，应单独设计、签名和手动验收。

## 当前产品决定

在 Endpoint Security 方案完成前，项目的可验收目标是：

1. 可靠识别能被 `NSWorkspace` 通知覆盖的应用启动。
2. 对受保护应用返回 `requiresAuthentication`。
3. 对未保护应用返回 `allowed`。
4. 清楚提示用户当前版本不能保证阻止所有第三方应用启动。
