# Contributing to Mac App Lock

Thank you for contributing. The goal is to keep this macOS SwiftUI MVP readable, testable, and explicit about platform limits.

## Before you start

1. Read `AGENTS.md`, `REQUIREMENTS.md`, and `TASKS.md`.
2. Confirm that the change fits the current MVP scope. Add a design note before working on system-level enforcement.
3. Never commit `.build/`, `dist/`, user data, Keychain exports, credentials, or local signing material.

## Development workflow

```bash
swift test
swift build
```

Changes that affect real desktop behavior should include unit-test coverage and manual steps in `docs/MANUAL_TEST_PLAN.en.md`.

## Commit requirements

- Keep each commit focused on one topic.
- Use a clear imperative message, for example `Fix repeated authentication`.
- Explain the reason for the change, the verification performed, and known limitations.
- Avoid unnecessary third-party dependencies.
- Never put passwords, tokens, or personal paths in logs, tests, or documentation.

## Pull requests

Include a summary, test commands and results, manual verification steps for UI or permissions, and any compatibility or platform-limit impact.
