# macOS Platform Limits

## What the current implementation can do

The project uses `NSWorkspace` launch and activation notifications plus a frontmost-app poller. The resulting path is evaluated by `AppProtectionCoordinator`, which can require authentication for protected applications. The runtime attempts to quit the protected app, including a forced quit if the initial request fails, then reopens it after authentication. Unsaved changes can be lost.

Quitting a still-unlocked app starts a five-minute reentry period. Sleep and session changes can also start that period if enabled. Pausing or quitting Mac App Lock stops monitoring and clears temporary unlocks.

## What it cannot guarantee

`NSWorkspace` does not provide a reliable “cancel before launch” mechanism for arbitrary third-party apps. The current version may detect an app after the process has started, so it cannot promise that the first window is never shown.

## Accessibility permission

The first-run guide checks Accessibility status. You can defer it. The current monitor uses workspace events and polling without controlling other apps through Accessibility.

## Future system-level enforcement

A stronger design would require Endpoint Security and a System Extension with the required Apple entitlement, signing, installation, and manual approval flow. That is a separate product milestone, not an assumption of this MVP.

## Can this become a built-in macOS program?

A regular app cannot become an Apple system component or inherit system-process trust. The current project can be installed in `/Applications`, registered as a login item through `SMAppService.mainApp`, and run as a menu bar utility through `LSUIElement`. This provides a system-tool-like installation experience.

Stronger pre-execution enforcement requires a main app plus an Endpoint Security System Extension. The extension would subscribe to `ES_EVENT_TYPE_AUTH_EXEC` and respond to authorization events for protected bundle identifiers. Apple entitlement approval, same-Team-ID signing, notarization or Mac App Store distribution, user approval, and Full Disk Access are required.
