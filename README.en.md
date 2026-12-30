# Mac App Lock

[中文说明](README.md) · [Changelog](CHANGELOG.md) · [Manual test plan](docs/MANUAL_TEST_PLAN.en.md)

**0.3.0 · macOS 13 or later · SwiftUI + AppKit**

Mac App Lock runs in the background and asks for Touch ID or a password when you open or switch to a protected app. Closing the management window keeps protection running. The current interface is in Chinese.

> [!WARNING]
> Mac App Lock attempts to quit a protected app after detecting it and reopens it after authentication. Its window may appear briefly. A forced quit can lose unsaved work. Try Calculator first.

## Install and run

[Download Mac App Lock v0.3.0 (ZIP)](https://github.com/arialuna66/MacAppLock/releases/download/v0.3.0/MacAppLock-macOS.zip) for Apple silicon Macs running macOS 13 or later. No Xcode installation is required.

Unzip the archive, drag `MacAppLock.app` into Applications, and double-click it. Use the menu bar lock icon to open the management window.

This build is not notarized by Apple. macOS may display a warning on first launch. On Intel Macs, [build from source](docs/RUN_WITHOUT_XCODE.en.md).

## Protect your first app

1. Click **添加应用** and select Calculator. The list saves automatically and ignores duplicate paths.
2. Open Calculator. If you have no separate password, click **使用 Mac 身份验证** and follow the macOS prompt.
3. To set an App Lock password, click **设置或修改密码…**. Initial setup requires Mac authentication. Changing it requires the current password. Once configured, use the App Lock password or Touch ID on supported Macs.
4. Select an app and click **移除保护…**, press Delete, or use the context menu. Each removal requires fresh authentication even after a recent unlock. Cancelling or failing authentication keeps the rule. Successful removal leaves the app and its files intact.

## Background operation and shortcuts

| Global shortcut | Action |
| --- | --- |
| ⌃⌥⌘L (Control + Option + Command + L) | Show or hide the window without changing protection |
| ⌃⌥⌘P (Control + Option + Command + P) | Pause or resume protection. Pausing requires authentication. |

Shortcuts work while Mac App Lock is running. Hide the menu bar icon in **通用设置**. If shortcut registration fails, the menu bar entry stays visible. You can always reopen the window by opening `MacAppLock.app` in Finder.

Quitting through the menu bar or settings requires authentication. Pausing or quitting stops monitoring and clears temporary unlocks.

## General settings

- **Appearance** lets you show icons with names, icons only, names only, or full paths. Choose a list font size of 12–22 pt. Hover over a row to see its path.
- **Unlock duration** can last until the app quits, for 5 minutes, or for 15 minutes. The next detected launch or activation checks the duration.
- **Grace period** allows reopening an app within five minutes if it was still unlocked when it quit. The optional sleep setting applies the same grace period to sleep and session changes.

### Launch at login

Changing the login mode requires authentication. Follow any prompt to approve the login item in System Settings.

| Mode | After signing in to macOS |
| --- | --- |
| 不自动启动 | Open Mac App Lock manually to start protection |
| 登录后自动保护 | Launch and start protection automatically |
| 验证后开始保护 | Launch and wait for authentication. If cancelled, click “开启保护” to retry. |

**Confirmation mode requires authentication every time Mac App Lock starts, including manual launches. Apps remain unprotected while waiting.**

## How it works and where protection ends

- Mac App Lock uses `NSWorkspace` notifications and polling to detect launches and foreground changes. It matches paths or bundle IDs. Events can be missed, and detection happens after execution begins.
- You can defer the first-run Accessibility guide. Current monitoring works without Accessibility access.
- Mac App Lock runs in your user session. Force-quitting it or changing local preferences can bypass protection. It does not encrypt other apps’ files or install a system extension. See [Platform limits](docs/PLATFORM_LIMITS.en.md).
- The app list and preferences stay local. Keychain stores the App Lock password hash. The project has no telemetry, cloud sync, or remote password recovery.

## Development and verification

[Building from source](docs/RUN_WITHOUT_XCODE.en.md) requires a Swift 6 toolchain and a compatible macOS SDK. To debug in Xcode, open [Package.swift](Package.swift), select `MacAppLock` and `My Mac`, then press ⌘R. Use the packaged app to test login items.

In the [source tree](Sources/MacAppLock), `AppRuntime` handles protection state and authentication requests, `AppProtectionCoordinator` tracks unlocks, and `WorkspaceApplicationLaunchMonitor` observes app activity. The [tests](Tests/MacAppLockTests) cover persistence, cancellation, stale callbacks, startup confirmation, pausing, and migration of older preferences.

```bash
swift test
swift build -c release
./Scripts/package_app.sh
codesign --verify --deep --strict dist/MacAppLock.app
```

Version 0.3.0 passed 31 automated tests, a local Release build, and app signature verification. Hardware Touch ID, global shortcut conflicts, and login behavior still require [manual testing](docs/MANUAL_TEST_PLAN.en.md).

[Contributing](CONTRIBUTING.en.md) · [Security policy](SECURITY.en.md) · [Requirements](REQUIREMENTS.md) · [Task history](TASKS.md) · [Development guidelines](AGENTS.md) · [Icon source](docs/ICON_SOURCE.md) · [Publishing](docs/GITHUB_PUBLISHING.en.md) · [MIT license](LICENSE)
