# Contributing to Mac App Lock

[English version](CONTRIBUTING.en.md)

感谢参与。项目的目标是保持一个容易阅读、容易测试的 macOS SwiftUI MVP。

## 开始前

1. 阅读 `AGENTS.md`、`REQUIREMENTS.md` 和 `TASKS.md`。
2. 确认变更属于当前 MVP 范围；如果涉及系统级拦截，请先补充设计文档。
3. 不要提交 `.build/`、`dist/`、用户数据、Keychain 内容或本地签名材料。

## 开发流程

```bash
swift test
swift build
```

对影响真实桌面行为的改动，补充对应的单元测试和 `docs/MANUAL_TEST_PLAN.md` 手动验收步骤。

## 提交要求

- 每个提交只解决一个主题。
- 提交信息使用清晰的动词，例如 `Fix repeated authentication`。
- 说明改动原因、验证方式和已知限制。
- 不引入不必要的第三方依赖。
- 不在日志、测试输出或文档中写入密码、令牌或个人路径。

## Pull Request

Pull Request 至少应包含：

- 变更摘要
- 测试命令及结果
- 如涉及 UI 或权限，附手动验收步骤
- 对平台限制或兼容性影响的说明
