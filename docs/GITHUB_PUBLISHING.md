# GitHub 发布说明

[English version](GITHUB_PUBLISHING.en.md)

## 当前状态

当前远程仓库是 [github.com/arialuna66/MacAppLock](https://github.com/arialuna66/MacAppLock)，默认分支为 `main`。

项目已经具备：

- `main` 分支
- `.gitignore`
- MIT License
- README、贡献指南和安全策略
- GitHub Actions 的 macOS 测试工作流
- 推送版本标签后自动构建并创建 Release 的工作流
- Issue 和 Pull Request 模板

本地仓库不会提交 `.build/`、`dist/`、Keychain 数据、密码、令牌或签名材料。

## 新仓库发布

如果要把项目复制到另一个 GitHub 仓库，需要先完成 GitHub 账号授权，并确定仓库名称和公开性。

授权完成后，在项目根目录执行：

```bash
git remote add origin https://github.com/<OWNER>/MacAppLock.git
git commit -m "Initial Mac App Lock MVP"
git push -u origin main
```

不要把 GitHub token 写进命令、脚本、README 或远程 URL。优先使用 GitHub 官方登录流程、系统凭据管理器或已连接的 GitHub 集成。

当前仓库的日常更新流程是：

```bash
git add .
git commit -m "Describe the change"
git -c http.version=HTTP/1.1 push origin main
```

## 发布后检查

1. 打开仓库主页，确认 README、许可证和默认分支正确。
2. 查看 Actions，确认 macOS 测试工作流通过。
3. 在仓库 Settings → Collaborators 中检查访问权限。
4. 如果要发布可下载 App，另行配置 Apple Developer 签名、公证和 Release 流程；当前脚本只做本地 ad-hoc 签名。

## 自动发布安装包

推送符合 `v*.*.*` 格式的标签后，`.github/workflows/release.yml` 会在 macOS runner 上运行打包脚本，生成 `MacAppLock-macOS.zip`，并使用 GitHub Actions 权限创建 Release。

```bash
git tag -a v0.2.1 -m "Mac App Lock v0.2.1"
git push origin v0.2.1
```
