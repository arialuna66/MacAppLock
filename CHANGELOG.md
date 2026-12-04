# Changelog

## Unreleased

- 补充 GitHub 仓库说明、贡献指南和安全策略。
- 增加 GitHub Actions 的 macOS 构建与测试流程。
- 修复认证成功后因重复启动/激活事件导致的重复密码弹窗。
- 认证后的应用在终止前保持解锁，终止后下一次启动重新验证。

## 0.1.0

- 完成 SwiftUI MVP。
- 支持受保护应用列表、Keychain 密码哈希、Touch ID 回退和菜单栏后台入口。
- 支持登录后自动启动和本地 `.app` 打包。
