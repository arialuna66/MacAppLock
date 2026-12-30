# 不打开 Xcode 运行 Mac App Lock

[English version](RUN_WITHOUT_XCODE.en.md)

直接运行打包好的 `MacAppLock.app` 无需安装 Xcode 或 Swift。要从源码构建，请准备 Swift 6 工具链和兼容的 macOS SDK。

## 从源码构建

```bash
git clone https://github.com/arialuna66/MacAppLock.git
cd MacAppLock
./Scripts/package_app.sh
open dist
```

默认生成适用于本机架构的 `dist/MacAppLock.app`。要同时包含 Apple 芯片和 Intel 版本，可用 `./Scripts/package_app.sh --universal`。脚本会生成图标、签名并验证应用包。

### 只安装命令行工具

可使用 Apple 的[独立命令行工具](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)。不同版本的 SDK 所含组件可能不同。本机使用 Swift 6.4.2 和默认 macOS 27.2 SDK 构建时缺少 `SwiftUIMacros`。如果你遇到同样的问题，且已安装以下 26.5 SDK，可在项目目录中运行这条已验证的命令。它只影响这次构建。

```bash
DEVELOPER_DIR=/Library/Developer/CommandLineTools \
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
./Scripts/package_app.sh
```

没有该 SDK 时，可以使用包含 SwiftUI 插件的完整 Xcode 工具链，仍然可以在终端打包。

## 启动应用

```bash
open dist/MacAppLock.app
```

也可以把 `dist/MacAppLock.app` 拖到“应用程序”目录，以后直接从 Finder 启动，不需要打开 Xcode。

应用默认隐藏 Dock 图标。按 ⌃⌥⌘L 显示或隐藏窗口，按 ⌃⌥⌘P 暂停或恢复保护。隐藏菜单栏图标后，可以再次从访达打开应用。关闭主窗口不会暂停保护。

## 登录启动

在“通用设置”中选择“不自动启动”“登录后自动保护”或“验证后开始保护”。确认模式下，每次启动应用锁都要验证，取消后暂不保护。若系统要求批准，请按页面提示前往系统设置。首次试用可先保护“计算器”，避免其他应用被关闭而丢失未保存的内容。

## 当前限制

应用使用本地临时签名，尚未公证。监控只在开启保护时工作，详见[平台限制](PLATFORM_LIMITS.md)。
