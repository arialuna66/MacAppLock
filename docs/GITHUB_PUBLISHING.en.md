# GitHub Publishing Guide

## Current repository setup

The current remote repository is [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock), with `main` as the default branch.

The repository includes:

- `main` as the default branch
- `.gitignore`
- MIT License
- Chinese and English README files
- macOS GitHub Actions build and test workflow
- automatic Release creation when a version tag is pushed
- Issue and Pull Request templates

Build products, Keychain data, credentials, and local signing material are excluded from Git.

## Push a local update

```bash
git add .
git commit -m "Describe the change"
git -c http.version=HTTP/1.1 push origin main
```

Never put a GitHub token in a remote URL, shell history, README, or script. Use the browser login flow, a credential helper, or an SSH key.

## Runner selection and queues

Pushes and PRs to main and manual CI runs execute Swift tests on the host architecture. They build a universal app, check both arm64 and x86_64 slices, and verify the signature. New CI runs supersede older runs on the same branch or PR. The job timeout applies after a runner starts work.

The default runner is `macos-15-intel` with Xcode 26.3. If that queue is congested, set the repository variable `MACOS_RUNNER` to `macos-26` in **Settings → Secrets and variables → Actions → Variables** to switch to Apple silicon. Remove the variable to restore the default. Start a new check under **Actions → CI → Run workflow**. Test the desktop experience separately on each architecture.

## Automatic app releases

1. Run `./Scripts/package_app.sh --universal` locally. The build uses an ad-hoc signature and has no Apple notarization.
2. Once CI passes, push a new version tag in the form `v1.2.3`. The numeric part must match `CFBundleShortVersionString` in `Resources/MacAppLock-Info.plist`.
3. A Linux job checks for an existing release before requesting a Mac. The Mac tests, builds and checks architectures, signature and archive integrity. It checks for duplicates again before uploading `MacAppLock-macOS.zip`. Failed lookups stop publication. Existing assets stay intact.
4. If the release job cannot acquire a runner, switch the variable and use **Re-run all jobs** on that release run. Older tags use their original workflow. Leave published tags in place.

These changes apply only to commits containing the new workflow. The published v0.3.0 archive remains arm64-only.
