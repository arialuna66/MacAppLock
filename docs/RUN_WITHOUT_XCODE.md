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

应用启动后会显示菜单栏锁图标。关闭主窗口后，菜单栏入口仍会保留，点击“打开 Mac App Lock”可以重新打开设置窗口。

当前版本是菜单栏后台工具，默认不在 Dock 中显示普通应用图标。首次启动时如果主窗口没有立即出现，请点击菜单栏中的锁图标，再选择“打开 Mac App Lock”。

启动监听检测到受保护应用后，App Lock 会先尝试 Touch ID。Touch ID 不可用或取消时，会显示密码输入窗口。验证成功后，在目标应用真正退出前保持解锁，避免点击界面、切换窗口或重复激活时再次弹窗。

## 登录后自动启动

首次把 App 拖到“应用程序”目录后，打开“系统设置 → 通用 → 登录项”，在“登录时打开”中添加 `MacAppLock.app`。以后登录 macOS 时，系统会自动启动它。

也可以在 Finder 中将 `dist/MacAppLock.app` 拖到“应用程序”目录，然后从那里启动。这样应用路径固定，系统登录项和钥匙串配置也更稳定。

当前仓库地址是 [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock)。从 GitHub 下载源码后，先运行打包脚本，再把生成的 App 拖入“应用程序”。首次打开本地 ad-hoc 签名版本时，如果 macOS 显示开发者无法验证，请在 Finder 中右键应用并选择“打开”。

## 当前限制

当前打包脚本解决的是独立运行和登录后启动。`AppProtectionCoordinator` 已在 `MacAppLockApp` 启动时开始监听，但系统级拦截仍受 `docs/PLATFORM_LIMITS.md` 中记录的 macOS 能力边界限制。
