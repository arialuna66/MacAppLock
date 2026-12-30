# Mac App Lock

[中文说明](README.md) · English README

A macOS App Lock learning project built with SwiftUI and Apple-native frameworks. The current build can run as a persistent menu bar utility without Xcode.

Mac App Lock lets users select `.app` bundles to protect, set a password, and show an authentication window when a protected app is detected. It also includes a menu bar entry, Touch ID fallback, login-item support, unit tests, and a local packaging script that creates a Finder-launchable app.

> Important: this is a local MVP, not a system-grade security product. A normal macOS app cannot guarantee that every third-party app is blocked before its first window appears. See [Platform limits](docs/PLATFORM_LIMITS.en.md).

## Features

- Add, remove, and persist protected applications
- Store a password hash in Keychain rather than plaintext in normal preferences
- Password authentication with Touch ID when available
- Menu bar background entry for reopening settings
- Launch at login support
- Runs as a menu bar utility without a normal Dock application icon
- Application launch, activation, and frontmost-app monitoring with event de-duplication
- Configurable unlock duration: until termination, 5 minutes, or 15 minutes
- Clear unlock state after screen lock, sleep, or session deactivation
- Store Bundle IDs so moved or updated apps can still be recognized
- Exponential delay after incorrect passwords
- First-run Accessibility permission guidance
- Swift Testing coverage for core logic
- Scripted release packaging without opening Xcode

## Requirements

- macOS 13 or later
- Swift 6 / Xcode Command Line Tools
- Xcode 15 or later if you want to edit and run the package in Xcode

## Quick start

```bash
git clone https://github.com/arialuna66/MacAppLock.git
cd MacAppLock
swift test
swift build
```

To open the package in Xcode:

```bash
open Package.swift
```

## Build an app that runs without Xcode

```bash
./Scripts/package_app.sh
open dist/MacAppLock.app
```

The script builds a Release binary, creates the app icon, writes `Info.plist`, and applies a local ad-hoc signature. See [Run without Xcode](docs/RUN_WITHOUT_XCODE.en.md).

The current packaged version is `0.2.1`. Drag `dist/MacAppLock.app` into `/Applications` and launch it from Finder without keeping Xcode open. It runs as a menu bar utility and does not show a normal Dock icon.

## First use

1. Launch `MacAppLock.app`.
2. Add one or more `.app` bundles in the settings window.
3. Set a password; Macs with Touch ID can use biometric authentication.
4. Keep the menu bar item running for background monitoring. Enable “Launch at login” if needed.
5. Open a protected app and complete authentication.

If the main window does not appear automatically, click the lock icon in the menu bar and choose “Open Mac App Lock.” macOS may require right-clicking the locally ad-hoc signed app and choosing “Open” the first time.

If macOS asks for Accessibility permission, allow Mac App Lock in **System Settings → Privacy & Security → Accessibility**. This permission does not turn a normal app into a system-level process blocker.

## Project layout

```text
MacAppLock/
├── Sources/MacAppLock/       # SwiftUI UI, authentication, persistence, monitoring
├── Tests/MacAppLockTests/    # Unit tests
├── Resources/                # Info.plist and icon source
├── Scripts/                  # Local app packaging
├── docs/                     # Platform, testing, and publishing guides
├── AGENTS.md                 # Coding Agent rules
├── REQUIREMENTS.md           # Product requirements and boundaries
└── TASKS.md                  # Tracked implementation tasks
```

## Can this become a built-in macOS program?

The project can behave like a system utility. The packaged app uses `LSUIElement` and a menu bar entry, so it can stay in the menu bar without a normal Dock icon. Put `MacAppLock.app` in `/Applications` and enable launch at login for a system-tool-like experience.

Blocking a protected process before it executes requires a separate Endpoint Security System Extension. That design needs a dedicated Xcode target, the `com.apple.developer.endpoint-security.client` entitlement, system-extension installation, Developer ID signing, notarization, and user approval. It remains a separately installed product rather than an Apple-built-in macOS component.

## Privacy and security boundaries

- The protected-app list and credentials stay on the local Mac.
- The project has no telemetry, cloud sync, or network upload feature.
- The password hash is stored in Keychain; there is no remote password recovery.
- This project does not replace an Endpoint Security/System Extension design and is not an enterprise enforcement product.

## Test and release checks

```bash
swift test
swift build -c release
./Scripts/package_app.sh
codesign --verify --deep --strict dist/MacAppLock.app
```

See the [manual test plan](docs/MANUAL_TEST_PLAN.en.md) before distributing a build.

The current build has been verified locally with `swift test`, `swift build -c release`, app packaging, and `codesign --verify --deep --strict`.

## Documentation

- [中文 README](README.md)
- [Platform limits](docs/PLATFORM_LIMITS.en.md)
- [Run without Xcode](docs/RUN_WITHOUT_XCODE.en.md)
- [Manual test plan](docs/MANUAL_TEST_PLAN.en.md)
- [GitHub publishing](docs/GITHUB_PUBLISHING.en.md)
- Pushing a `v*.*.*` tag automatically builds the app and creates a GitHub Release
- [Icon source](docs/ICON_SOURCE.md)
- [Contributing](CONTRIBUTING.en.md)
- [Security policy](SECURITY.en.md)
- [Changelog](CHANGELOG.md)

## License

MIT License. See [LICENSE](LICENSE).
