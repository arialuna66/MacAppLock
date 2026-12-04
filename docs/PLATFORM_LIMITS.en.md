# macOS Platform Limits

## What the current implementation can do

The project uses `NSWorkspace` launch and activation notifications plus a frontmost-app poller. The resulting path is evaluated by `AppProtectionCoordinator`, which can require authentication for protected applications. The coordinator also clears temporary unlock state after termination, screen sleep, or session deactivation.

## What it cannot guarantee

`NSWorkspace` does not provide a reliable “cancel before launch” mechanism for arbitrary third-party apps. The current version may detect an app after the process has started, so it cannot promise that the first window is never shown.

## Accessibility permission

Accessibility permission can improve desktop observation and UI interaction, but it is not a system-level process-execution boundary. The app presents a first-run guide for **System Settings → Privacy & Security → Accessibility**.

## Future system-level enforcement

A stronger design would require Endpoint Security and a System Extension with the required Apple entitlement, signing, installation, and manual approval flow. That is a separate product milestone, not an assumption of this MVP.
