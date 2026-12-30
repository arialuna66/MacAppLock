# Changelog

## Unreleased

- 将 App Lock 运行说明更新为菜单栏后台工具模式。
- 补充实际 GitHub 仓库地址、首次打开 ad-hoc 签名 App 的说明和本机验证结果。
- 记录当前版本作为系统工具运行时的 Dock、登录启动和平台权限边界。

## 0.2.1

- 添加中英文 GitHub 文档互链。
- 增加按版本标签自动构建并发布 macOS 安装包的 GitHub Actions 工作流。
- 将 GitHub Actions runner 固定为受支持的 macOS 15。

## 0.2.0

- 补充 GitHub 仓库说明、贡献指南和安全策略。
- 增加 GitHub Actions 的 macOS 构建与测试流程。
- 修复认证成功后因重复启动/激活事件导致的重复密码弹窗。
- 认证后的应用在终止前保持解锁，终止后下一次启动重新验证。
- 增加认证有效期、锁屏/睡眠后重新验证和 Bundle ID 识别。
- 增加密码错误递增等待和首次运行辅助功能权限引导。

## 0.1.0

- 完成 SwiftUI MVP。
- 支持受保护应用列表、Keychain 密码哈希、Touch ID 回退和菜单栏后台入口。
- 支持登录后自动启动和本地 `.app` 打包。
