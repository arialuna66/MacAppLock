# Mac App Lock Manual Test Plan

## Preparation

1. Build `dist/MacAppLock.app` or open `Package.swift` in Xcode.
2. Prepare an app that can be safely closed, such as Calculator.
3. If prompted, grant Accessibility permission in System Settings.

## List management

- [ ] The empty state is clear on first launch.
- [ ] Add an `.app` and confirm its path appears.
- [ ] Add the same app again and confirm no duplicate appears.
- [ ] Remove an entry and confirm the empty state returns.
- [ ] Relaunch Mac App Lock and confirm the list persists.

## Password and biometrics

- [ ] Set a password using matching confirmation fields.
- [ ] Confirm mismatched passwords are rejected.
- [ ] Change the password using the correct current password.
- [ ] If Touch ID is available, confirm it is attempted first.
- [ ] Cancel Touch ID and complete the password fallback.
- [ ] Enter incorrect passwords repeatedly and confirm the delay increases.

## Unlock policy

- [ ] Select “Until termination” and confirm repeated activation does not prompt again.
- [ ] Select 5 minutes and confirm repeated activation within the period does not prompt again.
- [ ] Quit the protected app and launch it again; confirm authentication is required.
- [ ] Lock or sleep the Mac, resume, and confirm the unlock state is cleared.

## Bundle identity and permissions

- [ ] Move a safe test app and confirm its Bundle ID still identifies it.
- [ ] Confirm the first-run Accessibility guide opens the correct System Settings page.

## Platform boundary

- [ ] Do not treat `NSWorkspace` detection as guaranteed pre-launch blocking.
- [ ] Record any app that is not visible to the normal workspace notifications.
