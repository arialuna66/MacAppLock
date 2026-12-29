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

## 是否可以变成电脑内置程序

普通 App 不能注册成 Apple 的系统内置组件，也不能获得系统进程的默认信任。当前项目可以安装到 `/Applications`，通过 `SMAppService.mainApp` 作为登录项，并使用 `LSUIElement` 以菜单栏后台工具形态运行。这是“系统工具式安装”，不是 macOS 原生 App Lock。

要实现更接近系统级的执行前拦截，架构需要变成“主 App + Endpoint Security System Extension”。主 App 负责配置受保护 Bundle ID、密码和 Touch ID，系统扩展订阅 `ES_EVENT_TYPE_AUTH_EXEC`，在执行事件仍处于授权阶段时返回允许或拒绝。扩展需要 Apple 授予 Endpoint Security entitlement，和主 App 使用同一个 Team ID 签名，并通过公证或 Mac App Store 分发。安装后用户还需要批准扩展和 Full Disk Access 权限。

这条路线可以提供更强的进程执行控制，但仍然受系统扩展生命周期、用户授权、签名、公证和 Apple entitlement 审核约束。它不能在没有这些条件的情况下由当前 Swift Package 自动升级成“电脑内置程序”。

## 当前产品决定

在 Endpoint Security 方案完成前，项目的可验收目标是：

1. 可靠识别能被 `NSWorkspace` 通知覆盖的应用启动。
2. 对受保护应用返回 `requiresAuthentication`。
3. 对未保护应用返回 `allowed`。
4. 清楚提示用户当前版本不能保证阻止所有第三方应用启动。
