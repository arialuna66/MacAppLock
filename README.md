# Mac App Lock

[English](README.en.md) · [更新记录](CHANGELOG.md) · [手动验收清单](docs/MANUAL_TEST_PLAN.md)

**0.3.0 · macOS 13 及以上 · SwiftUI + AppKit**

Mac App Lock 是一款在 Mac 后台运行的应用锁。你可以选择要保护的应用，在打开或切回这些应用时用 Touch ID 或密码解锁。关闭管理窗口后，保护会继续运行。

> [!WARNING]
> 应用锁在检测到目标应用运行后尝试将它退出，验证成功后再重新打开。目标窗口可能短暂出现，强制退出可能导致未保存的内容丢失。建议先用“计算器”试用。

## 安装和运行

**已有 `MacAppLock.app`**

先退出旧版。把新版移到“应用程序”文件夹，双击打开。请从固定位置运行后再设置登录启动。打包版不会出现在 Dock，默认在菜单栏显示锁图标。

**从源码构建**

项目使用 Swift 6 工具链，无第三方包依赖。在安装了相应开发工具的 Mac 上运行以下命令。

```bash
git clone https://github.com/arialuna66/MacAppLock.git
cd MacAppLock
./Scripts/package_app.sh
open dist
```

将生成的 `MacAppLock.app` 拖到“应用程序”文件夹即可独立使用。脚本使用本地临时签名，应用未经 Apple 公证。详见[独立运行指南](docs/RUN_WITHOUT_XCODE.md)。

**在 Xcode 中调试**

用支持 Swift 6 的 Xcode 打开根目录的 [Package.swift](Package.swift)，选择 `MacAppLock` 和 `My Mac`，按 ⌘R。测试登录启动时，请使用打包后的应用。

## 保护第一个应用

1. 点击 **添加应用**，选择“计算器”。列表会自动保存，重复添加相同路径只保留一项。
2. 打开“计算器”。未设置独立密码时，点击 **使用 Mac 身份验证**，按系统提示完成验证。
3. 如需独立密码，点击 **设置或修改密码…**。首次设置需验证 Mac 身份，修改时需输入当前密码。设置后可以用 App Lock 密码或设备支持的 Touch ID 解锁。
4. 要取消保护，选中应用后点击 **移除保护…**，也可按 Delete 或使用右键菜单。即使刚解锁也要重新验证。取消或验证失败会保留原规则，成功后应用及文件仍留在电脑上。

## 快捷键与后台运行

| 全局快捷键 | 功能 |
| --- | --- |
| ⌃⌥⌘L（Control + Option + Command + L） | 显示或隐藏管理窗口，保持当前保护状态 |
| ⌃⌥⌘P（Control + Option + Command + P） | 暂停或恢复保护，暂停前需要验证 |

快捷键仅在应用锁运行时有效。可在 **通用设置** 隐藏菜单栏图标。如果快捷键注册失败，程序会保留菜单栏入口。找不到窗口时，在访达中再次打开 `MacAppLock.app`。

通过菜单栏或通用设置退出应用锁需验证。暂停或退出后，应用锁停止监控并清除临时解锁状态。

## 通用设置

- **列表外观** 支持图标和名称、仅图标、仅名称、完整路径，字号可设为 12–22 pt。将指针停在列表项上可查看路径。
- **认证有效期** 可选“直到应用退出”、5 分钟或 15 分钟。应用锁会在下次检测到启动或切回时检查有效期。
- **免密重入** 在认证仍有效时退出受保护应用，5 分钟内重新打开可免密进入。开启睡眠相关选项后，睡眠或会话切换也会触发这一宽限期。

### 登录启动

更改登录方式需要验证。如果页面提示批准登录项，请按提示前往系统设置。

| 方式 | 登录 Mac 后的行为 |
| --- | --- |
| 不自动启动 | 手动打开应用锁后开始保护 |
| 登录后自动保护 | 自动运行并开始保护 |
| 验证后开始保护 | 自动运行并等待验证，取消后保持等待，可点击“开启保护”重试 |

**选择“验证后开始保护”时，每次重新启动应用锁都要验证，包括手动启动。等待期间不保护应用。**

## 工作方式与限制

- 通过 `NSWorkspace` 监听启动、激活和前台切换，并按路径或 Bundle ID 匹配应用。部分事件可能漏检，无法保证在进程执行前拦截。
- 首次打开可能显示辅助功能引导，可以选择稍后设置。当前监控逻辑不依赖辅助功能授权。
- 这是用户会话中的后台程序。强制退出进程或修改本地配置可能绕过保护。它不加密目标应用的文件，也没有安装系统扩展。详见[平台限制](docs/PLATFORM_LIMITS.md)。
- 列表和偏好设置保存在本机，独立密码的哈希保存在钥匙串中。项目没有遥测、云同步或远程密码找回功能。

## 开发与验证

[源码](Sources/MacAppLock) 中的 `AppRuntime` 管理保护状态和认证请求，`AppProtectionCoordinator` 处理解锁时限，`WorkspaceApplicationLaunchMonitor` 监听应用事件。[测试](Tests/MacAppLockTests) 覆盖规则保存、验证取消、过期回调、启动等待、暂停保护和旧版设置迁移等行为。

```bash
swift test
swift build -c release
./Scripts/package_app.sh
codesign --verify --deep --strict dist/MacAppLock.app
```

0.3.0 已在本机通过 31 项自动化测试、Release 构建和应用签名检查。真实 Touch ID、全局快捷键冲突和注销后重新登录仍需按[手动验收清单](docs/MANUAL_TEST_PLAN.md)验证。

[贡献指南](CONTRIBUTING.md) · [安全策略](SECURITY.md) · [项目需求](REQUIREMENTS.md) · [任务记录](TASKS.md) · [开发约定](AGENTS.md) · [图标来源](docs/ICON_SOURCE.md) · [GitHub 发布说明](docs/GITHUB_PUBLISHING.md) · [MIT 许可证](LICENSE)
