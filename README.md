# Mac App Lock

[English README](README.en.md) · 中文说明

一个使用 SwiftUI 和 Apple 原生框架编写的 macOS App Lock 学习项目。当前版本可以作为菜单栏常驻工具运行，不需要打开 Xcode。

它允许用户选择需要保护的 `.app`，设置密码，并在检测到受保护应用启动时显示认证窗口。项目同时包含菜单栏后台入口、Touch ID 回退、登录启动开关、单元测试和无需 Xcode 的本地打包脚本。

> 重要：当前版本是本地 MVP，不是系统级安全产品。macOS 的普通 App 无法保证在所有应用显示窗口前阻止其启动；详见 [平台限制](docs/PLATFORM_LIMITS.md)。

## 功能

- 添加、删除和持久化受保护应用路径
- 使用 Keychain 保存密码哈希，不在普通配置文件中保存明文密码
- 支持密码认证和 Touch ID（设备支持时）
- 通过菜单栏常驻入口打开设置
- 支持登录后自动启动
- 可作为菜单栏后台工具运行，不在 Dock 中显示普通应用图标
- 监听应用启动、激活和前台切换，并对重复事件去重
- 支持“直到应用退出 / 5 分钟 / 15 分钟”的认证有效期
- Mac 锁屏、睡眠或会话失活后自动清除解锁状态
- 保存 Bundle ID，应用移动位置或更新后仍可识别
- 密码错误时使用递增等待，降低重复尝试风险
- 首次运行提示辅助功能权限配置
- 使用 Swift Testing 编写可重复的单元测试
- 使用脚本生成可从 Finder 直接打开的 `.app`

## 环境要求

- macOS 13 或更高版本
- Swift 6 / Xcode Command Line Tools
- 如果要在 Xcode 中编辑，可使用 Xcode 15 或更高版本

## 快速开始

```bash
git clone https://github.com/arialuna66/MacAppLock.git
cd MacAppLock
swift test
swift build
```

直接用 Xcode 打开：

```bash
open Package.swift
```

## 生成无需 Xcode 的 App

```bash
./Scripts/package_app.sh
open dist/MacAppLock.app
```

打包脚本会构建 Release 版本、生成应用图标、写入 `Info.plist`，并进行本地 ad-hoc 签名。详细说明见 [独立运行指南](docs/RUN_WITHOUT_XCODE.md)。

当前打包版本为 `0.2.1`。将 `dist/MacAppLock.app` 拖入“应用程序”后，可以直接从 Finder 启动，不需要保持 Xcode 打开。应用以菜单栏后台工具运行，默认不显示 Dock 图标。

## 第一次使用

1. 启动 `MacAppLock.app`。
2. 在设置界面添加一个或多个 `.app`。
3. 设置密码；支持 Touch ID 的 Mac 可以使用指纹认证。
4. 如需后台运行，保持菜单栏图标存在；如需开机运行，打开“登录后自动启动”。
5. 第一次打开受保护应用时完成认证。

如果主窗口没有自动出现，点击菜单栏中的锁图标，再选择“打开 Mac App Lock”。首次打开本地 ad-hoc 签名版本时，macOS 可能要求在 Finder 中右键选择“打开”。

如果 macOS 提示辅助功能权限，请在“系统设置 → 隐私与安全性 → 辅助功能”中授权 MacAppLock。该权限不能把普通 App 变成系统级拦截器。

## 项目结构

```text
MacAppLock/
├── Sources/MacAppLock/       # SwiftUI 界面、认证、持久化和应用监视
├── Tests/MacAppLockTests/    # 单元测试
├── Resources/                # Info.plist 和应用图标源文件
├── Scripts/                  # 本地 App 打包脚本
├── docs/                     # 平台限制、手动测试和运行说明
├── AGENTS.md                 # Coding Agent 工作规则
├── REQUIREMENTS.md           # 产品需求和边界
└── TASKS.md                  # 可追踪任务清单
```

## “电脑内置程序”可行性

当前项目可以做成“系统工具形态”，但不能由普通第三方 App 直接变成 Apple 内置功能。现在的打包配置已经使用 `LSUIElement` 和菜单栏入口，运行后可隐藏 Dock 图标并常驻菜单栏。把 `MacAppLock.app` 放进 `/Applications`，再打开“登录后自动启动”，它的使用体验会接近系统内置后台工具。

如果目标是“在应用进程执行前由系统拒绝启动”，需要增加 Endpoint Security System Extension。该扩展需要单独的 Xcode target、`com.apple.developer.endpoint-security.client` entitlement、系统扩展安装权限、Developer ID 签名和公证。用户仍然需要在系统设置中批准相关权限，它不会成为 macOS 自带组件，也不能静默安装。

因此建议分两层推进：保留当前 SwiftUI 主程序作为设置、密码和认证界面，再增加一个 Endpoint Security 扩展作为可选的强制执行层。没有 Apple entitlement 和签名时，扩展不能作为可发布功能交付。

## 隐私和安全边界

- 应用列表和密码凭据只保存在本机。
- 项目没有网络上传、遥测或云同步功能。
- 密码通过 Keychain 保存哈希值；忘记密码时没有远程找回机制。
- 当前版本不能替代 Endpoint Security/System Extension 方案，也不适合作为企业级强制策略。

## 测试和发布前检查

```bash
swift test
swift build -c release
./Scripts/package_app.sh
codesign --verify --deep --strict dist/MacAppLock.app
```

手动验收清单见 [MANUAL_TEST_PLAN.md](docs/MANUAL_TEST_PLAN.md)。

当前版本已在本机完成 `swift test`、`swift build -c release`、应用打包和 `codesign --verify --deep --strict` 验证。

## 文档

- [Coding Agent 规则](AGENTS.md)
- [产品需求](REQUIREMENTS.md)
- [任务清单](TASKS.md)
- [平台限制](docs/PLATFORM_LIMITS.md)
- [无需 Xcode 运行](docs/RUN_WITHOUT_XCODE.md)
- [图标来源](docs/ICON_SOURCE.md)
- [GitHub 发布说明](docs/GITHUB_PUBLISHING.md)
- 推送 `v*.*.*` 标签后，GitHub Actions 会自动构建并创建 Release
- [变更记录](CHANGELOG.md)
- [English: Platform limits](docs/PLATFORM_LIMITS.en.md)
- [English: Run without Xcode](docs/RUN_WITHOUT_XCODE.en.md)
- [English: Manual test plan](docs/MANUAL_TEST_PLAN.en.md)
- [English: GitHub publishing](docs/GITHUB_PUBLISHING.en.md)

## 许可证

本项目使用 MIT License，见 [LICENSE](LICENSE)。
