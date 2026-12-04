# Security Policy

## Current security boundary

Mac App Lock is a local learning project. It stores a password hash in Keychain, but a normal macOS app cannot guarantee that every third-party app is blocked before its first window appears. Do not use this project as enterprise access control, parental control, or a compliance security product.

## Do not commit

- Passwords, password hashes, or Keychain exports
- GitHub tokens, signing certificates, private keys, or provisioning profiles
- User directories, real app lists, or diagnostic logs
- Screenshots containing personal information

## Reporting a security issue

Do not paste secrets into a public issue. Contact the repository maintainer privately and include the macOS version, chip architecture, reproducible steps, expected and actual behavior, and sanitized diagnostics.
