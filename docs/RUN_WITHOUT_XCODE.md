# 不打开 Xcode 运行 Mac App Lock

[English version](RUN_WITHOUT_XCODE.en.md)

Xcode 只参与开发和编译。打包完成后，`MacAppLock.app` 可以从 Finder、Spotlight 或“应用程序”目录启动。

## 创建应用包

在项目根目录运行：

```bash
./Scripts/package_app.sh
```

脚本会执行 Release 编译，把可执行文件放入标准 `.app` 目录，并进行本地 ad-hoc 签名。输出位置是：

```text
dist/MacAppLock.app
```

打包脚本还会把 `Resources/AppIcon.svg` 转换成 `AppIcon.icns`，因此 Finder 和“应用程序”目录会显示锁图标。

## 启动应用

```bash
open dist/MacAppLock.app
```

也可以把 `dist/MacAppLock.app` 拖到“应用程序”目录，以后直接从 Finder 启动，不需要打开 Xcode。

应用默认隐藏 Dock 图标。按 ⌃⌥⌘L 显示或隐藏窗口，按 ⌃⌥⌘P 暂停或恢复保护。隐藏菜单栏图标后，可以再次从访达打开应用。关闭主窗口不会暂停保护。

## 登录启动

在“通用设置”中选择“不自动启动”“登录后自动保护”或“验证后开始保护”。确认模式下，每次启动应用锁都要验证，取消后暂不保护。若系统要求批准，请按页面提示前往系统设置。首次试用可先保护“计算器”，避免其他应用被关闭而丢失未保存的内容。

当前仓库地址是 [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock)。从 GitHub 下载源码后，先运行打包脚本，再把生成的 App 拖入“应用程序”。首次打开本地 ad-hoc 签名版本时，如果 macOS 显示开发者无法验证，请在 Finder 中右键应用并选择“打开”。

## 当前限制

应用使用本地临时签名，尚未公证。监控只在开启保护时工作，详见[平台限制](PLATFORM_LIMITS.md)。
