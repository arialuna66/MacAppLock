# Mac App Lock Manual Test Plan

## Preparation

1. Build `dist/MacAppLock.app` or open `Package.swift` in Xcode.
2. Prepare an app that can be safely closed, such as Calculator.
3. If prompted, grant Accessibility permission in System Settings.

## List management

- [ ] The empty state is clear on first launch.
- [ ] Add an `.app`. Check all four list styles and font size persistence.
- [ ] Add the same app again and confirm no duplicate appears.
- [ ] Try removal via the button, context menu and Delete. Verify each prompts again, cancellation keeps the entry, and success removes only the selected rule.
- [ ] Relaunch Mac App Lock and confirm the list persists.

## Password and biometrics

- [ ] Cancel Mac authentication during initial password setup. Confirm nothing is saved, then retry and authenticate.
- [ ] Confirm mismatched passwords are rejected.
- [ ] Change the password using the correct current password.
- [ ] If Touch ID is available, select it in the authentication window.
- [ ] Cancel Touch ID and complete the password fallback.
- [ ] Enter incorrect passwords repeatedly and confirm the delay increases.

## Unlock policy

- [ ] Select “Until termination” and confirm repeated activation does not prompt again.
- [ ] Select 5 minutes and confirm repeated activation within the period does not prompt again.
- [ ] Quit an unlocked app. Check reentry within five minutes and authentication after more than five minutes.
- [ ] Enable the sleep policy, sleep for over five minutes and check that activation requires authentication.

## Bundle identity and permissions

- [ ] Move a safe test app and confirm its Bundle ID still identifies it.
- [ ] Confirm the first-run Accessibility guide opens the correct System Settings page.

## Platform boundary

- [ ] Do not treat `NSWorkspace` detection as guaranteed pre-launch blocking.
- [ ] Record any app that is not visible to the normal workspace notifications.

## Background operation and login

- [ ] Open the packaged app from Applications. Hide the menu bar icon and reopen the window via ⌃⌥⌘L and Finder. Closing the window keeps monitoring active.
- [ ] Press ⌃⌥⌘P and cancel. Check that protection remains active. Authenticate to pause and use the shortcut again to resume.
- [ ] Test all three login modes across logout and login. Verify manual startup, immediate protection and waiting for authentication respectively. In confirmation mode, cancel and verify the window shows the waiting state. Authenticate to start protection. Restore the original login preference.
