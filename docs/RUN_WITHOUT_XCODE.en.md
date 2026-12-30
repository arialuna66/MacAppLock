# Run Mac App Lock Without Xcode

Xcode is only needed for development and compilation. After packaging, `MacAppLock.app` can be launched from Finder, Spotlight, or the Applications folder.

## Build the app bundle

From the project root:

```bash
./Scripts/package_app.sh
```

The script builds the Release binary, creates a standard `.app` bundle, converts the SVG icon to `.icns`, and applies a local ad-hoc signature. The output is:

```text
dist/MacAppLock.app
```

## Launch

```bash
open dist/MacAppLock.app
```

You can also drag the app into `/Applications` and launch it from Finder. The optional menu bar item remains available after closing the window. Use ⌃⌥⌘L to toggle the window and ⌃⌥⌘P to pause or resume protection.

The current build runs as a menu bar utility and does not show a normal Dock application icon. If the main window does not appear on first launch, click the lock icon in the menu bar and choose “Open Mac App Lock.”

The source repository is [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock). After downloading the source, run the packaging script and drag the generated app into `/Applications`. For the local ad-hoc signed build, right-click the app and choose “Open” if macOS cannot verify the developer on first launch.

## Launch at login

Choose manual startup, automatic protection at login, or protection after confirmation in General Settings. Confirmation mode requires authentication on every cold start. Cancelling leaves protection off. Follow any approval prompt in System Settings.

## Authentication behavior

Use Touch ID or the App Lock password. Without a separate password, macOS verifies your identity. Each removal requires fresh authentication. Test with Calculator because the utility attempts to quit protected apps and unsaved changes may be lost.

## Known limits

The app is locally ad-hoc signed and is not notarized. System-level blocking is subject to the limits documented in [Platform limits](PLATFORM_LIMITS.en.md).
