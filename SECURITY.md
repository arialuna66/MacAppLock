# Security Policy

[English version](SECURITY.en.md)

## 当前安全边界

Mac App Lock 是本地学习项目。它使用 Keychain 保存密码哈希，但当前普通 macOS App 不能保证阻止所有第三方应用在显示界面前启动。因此不要把它当作企业级访问控制、家长控制或合规安全产品。

## 不要公开提交的内容

- 密码、密码哈希、Keychain 导出内容
- GitHub token、签名证书、私钥和 provisioning profile
- 用户目录、真实应用清单或诊断日志
- 任何包含个人信息的屏幕截图

## 报告问题

如果发现可能影响密码处理、凭据存储或未授权访问的问题，请不要在公开 Issue 中粘贴秘密信息。请先联系仓库维护者，并提供：

1. macOS 版本和芯片架构
2. 可复现步骤
3. 预期行为和实际行为
4. 脱敏后的日志或测试结果
