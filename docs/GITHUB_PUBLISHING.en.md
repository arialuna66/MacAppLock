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

## Release a downloadable app

```bash
./Scripts/package_app.sh
ditto -c -k --sequesterRsrc --keepParent dist/MacAppLock.app dist/MacAppLock-macOS.zip
```

Create a GitHub Release with a version tag such as `v0.2.0` and upload the zip file. The current app uses a local ad-hoc signature; Developer ID signing and notarization are still required for a polished public distribution.

## After publishing

1. Confirm both README languages render correctly.
2. Confirm the Actions workflow passes on macOS.
3. Check repository access and collaborator permissions.
4. Review the platform limitations before describing the app as a security product.

## Automatic app releases

When you push a tag matching `v*.*.*`, `.github/workflows/release.yml` builds the app on a macOS runner, creates `MacAppLock-macOS.zip`, and creates a GitHub Release using the workflow token.

```bash
git tag -a v0.2.1 -m "Mac App Lock v0.2.1"
git push origin v0.2.1
```
