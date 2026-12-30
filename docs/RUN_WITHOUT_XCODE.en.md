# Run Mac App Lock Without Xcode

Running the packaged `MacAppLock.app` requires no separate Xcode or Swift installation. Building from source requires a Swift 6 toolchain and a compatible macOS SDK.

## Build from source

```bash
git clone https://github.com/arialuna66/MacAppLock.git
cd MacAppLock
./Scripts/package_app.sh
open dist
```

The script generates an icon, signs the bundle, and verifies `dist/MacAppLock.app`. It defaults to the host architecture. Use `./Scripts/package_app.sh --universal` to include both Apple silicon and Intel.

### Standalone command-line tools

Apple offers [standalone command-line tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/). SDK contents vary. Our local Swift 6.4.2 build with the default macOS 27.2 SDK lacked `SwiftUIMacros`. If you encounter the same error and already have the 26.5 SDK below, this tested command selects it for one build only.

```bash
DEVELOPER_DIR=/Library/Developer/CommandLineTools \
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
./Scripts/package_app.sh
```

If that SDK is unavailable, the full Xcode toolchain includes the SwiftUI plugin and supports terminal builds.

## Launch

```bash
open dist/MacAppLock.app
```

You can also drag the app into `/Applications` and launch it from Finder. The optional menu bar item remains available after closing the window. Use ⌃⌥⌘L to toggle the window and ⌃⌥⌘P to pause or resume protection.

The current build runs as a menu bar utility and does not show a normal Dock application icon. If the main window does not appear on first launch, click the lock icon in the menu bar and choose “Open Mac App Lock.”

## Launch at login

Choose manual startup, automatic protection at login, or protection after confirmation in General Settings. Confirmation mode requires authentication on every cold start. Cancelling leaves protection off. Follow any approval prompt in System Settings.

## Authentication behavior

Use Touch ID or the App Lock password. Without a separate password, macOS verifies your identity. Each removal requires fresh authentication. Test with Calculator because the utility attempts to quit protected apps and unsaved changes may be lost.

## Known limits

The app is locally ad-hoc signed and is not notarized. System-level blocking is subject to the limits documented in [Platform limits](PLATFORM_LIMITS.en.md).
