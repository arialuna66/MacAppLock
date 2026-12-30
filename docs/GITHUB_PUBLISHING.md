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
4. 自动打包使用临时签名。发布前说明应用尚未经过 Apple 公证。

## 构建机与排队

CI 在推送到 main、向 main 提交 PR 或手动运行时执行。每次都在构建机本机架构运行 Swift 测试，再生成包含 arm64 和 x86_64 的通用应用并验证签名。同一分支或 PR 的新 CI 会取消旧 CI。超时限制只适用于已经开始运行的作业。

默认使用 `macos-15-intel` 和 Xcode 26.3。如果该队列持续拥堵，在 **Settings → Secrets and variables → Actions → Variables** 新建仓库变量 `MACOS_RUNNER`，值为 `macos-26`，改用 Apple 芯片构建机。删除变量即可恢复默认值。切换后从 **Actions → CI → Run workflow** 发起新的检查。两种架构均需单独做桌面验收。

## 自动发布安装包

1. 先在本机运行 `./Scripts/package_app.sh --universal` 并检查版本号。
2. 确认 main 通过 CI 后，为新版本推送形如 `v1.2.3` 的标签。标签数字必须与 `Resources/MacAppLock-Info.plist` 中的 `CFBundleShortVersionString` 一致。
3. 工作流在 Linux 上先查重，已有 Release 时跳过 macOS 作业。新版本通过测试、架构、签名和 ZIP 检查后，上传前再次查重。查询失败会中止发布，已上传文件不会被覆盖。
4. 如果新标签的构建机排队失败，可切换变量后在对应的发布任务中选择 **Re-run all jobs**。重跑旧标签使用该标签原有的工作流。不要重推或移动已发布的标签。

上述调整只影响包含新版工作流的提交。已发布的 v0.3.0 安装包仍仅含 arm64。
