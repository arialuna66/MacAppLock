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

You can also drag the app into `/Applications` and launch it from Finder. The menu bar item remains available after the main window is closed.

The current build runs as a menu bar utility and does not show a normal Dock application icon. If the main window does not appear on first launch, click the lock icon in the menu bar and choose “Open Mac App Lock.”

The source repository is [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock). After downloading the source, run the packaging script and drag the generated app into `/Applications`. For the local ad-hoc signed build, right-click the app and choose “Open” if macOS cannot verify the developer on first launch.

## Launch at login

Enable **Launch at login** inside the app, or manage it in **System Settings → General → Login Items**. The project uses the macOS Service Management API for this setting.

## Authentication behavior

The app attempts Touch ID first and falls back to the App Lock password. The unlock policy can keep an app unlocked until termination or for a limited period. Screen lock, sleep, and session deactivation clear the unlock state when that option is enabled.

## Known limits

The app is locally ad-hoc signed and is not notarized. System-level blocking is subject to the limits documented in [Platform limits](PLATFORM_LIMITS.en.md).
