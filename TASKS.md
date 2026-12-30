# Mac App Lock Tasks

## 使用规则

- 一次只推进一个任务。
- 开始任务前先读取 `AGENTS.md` 和 `REQUIREMENTS.md`。
- 完成后填写验证命令、结果和日期。
- 如果任务被环境问题阻塞，保留复现步骤，不要把它标记为完成。

## 阶段 1：项目约束和骨架

- [x] T001 创建项目目录和基础文档
  - 交付：`AGENTS.md`、`REQUIREMENTS.md`、`TASKS.md`
  - 验证：确认三个文件存在，内容分别包含工作规则、MVP 需求和任务状态
  - 结果：已创建，等待实际 Xcode 工程

- [x] T002 检查本机开发环境
  - 交付：记录 macOS、Xcode、Swift 和可用模拟测试命令
  - 验证：运行 `sw_vers`、`xcodebuild -version`、`swift --version`
  - 结果：macOS 27.2.1，Xcode 27.2，Swift 6.4.2。后续使用 `swift build` 和 `swift test` 做第一轮自动验证。

- [x] T003 创建最小 SwiftUI macOS 工程骨架
  - 交付：可由 Xcode 打开的 Swift Package，包含 SwiftUI App 和测试目标
  - 验证：运行 `swift build` 和 `swift test`
  - 结果：`swift build` 成功，`swift test` 通过 1 个测试。首次验证需要允许 Swift 使用本机开发缓存。

## 阶段 2：可测试的核心模型

- [x] T004 定义受保护应用模型和存储协议
  - 交付：`ProtectedApp` 模型和 `ProtectedAppStore` 协议
  - 验证：单元测试确认应用路径可作为稳定标识
  - 结果：已完成，下一步实现列表增删和持久化
- [x] T005 实现列表新增、删除、去重和持久化
  - 交付：`ProtectedAppList` 和 `UserDefaultsProtectedAppStore`
  - 验证：单元测试覆盖新增、重复路径、删除、重建后的恢复和空路径错误
  - 结果：已完成，下一步实现密码服务协议和 Keychain 适配层
- [x] T006 实现密码服务协议和 Keychain 适配层
  - 交付：`PasswordService`、`SecretStore` 和 `KeychainSecretStore`
  - 验证：测试密码哈希、正确和错误密码、空密码错误
  - 结果：已完成，下一步补齐 T007 的集中测试说明

- [x] T007 为 T004-T006 添加单元测试
  - 交付：模型、列表、持久化和密码服务测试
  - 验证：运行 `swift test`
  - 结果：6 个测试全部通过

## 阶段 3：SwiftUI 设置界面

- [x] T008 显示受保护应用列表和空状态
  - 交付：SwiftUI 列表、空状态和导航标题
  - 验证：运行 `swift build` 和 `swift test`
  - 结果：已完成，编译成功，6 个测试通过

- [x] T009 添加和移除应用路径
  - 交付：`.app` 文件选择器和列表删除操作
  - 验证：运行 `swift build` 和 `swift test`
  - 结果：已完成，编译成功，6 个测试通过。手动选择和删除仍需在 Xcode 中验收
- [x] T010 设置、修改和验证密码
  - 交付：SwiftUI 密码设置界面、当前密码校验和新密码确认
  - 验证：运行 `swift build` 和 `swift test`
  - 结果：已完成，编译成功，6 个测试通过。Keychain 交互仍需在 Xcode 中手动验收
- [x] T011 完成界面错误状态和可访问性标签
  - 交付：用户可读错误提示、取消选择处理和关键控件辅助功能标签
  - 验证：运行 `swift build` 和 `swift test`
  - 结果：已完成，编译成功，6 个测试通过

## 阶段 4：启动判断和系统适配

- [x] T012 定义应用启动事件和认证结果
  - 交付：`AppLaunchDecision` 和 `AppLaunchEvaluator`
  - 验证：测试受保护应用、未保护应用和空路径
  - 结果：已完成，8 个测试全部通过
- [x] T013 实现系统事件适配层
  - 交付：`ApplicationLaunchMonitoring` 和 `WorkspaceApplicationLaunchMonitor`
  - 验证：模拟 `NSWorkspace.didLaunchApplicationNotification`，确认启动和停止监听行为
  - 结果：已完成，9 个测试全部通过
- [x] T014 用测试替身验证受保护和未保护路径
  - 交付：`AppProtectionCoordinator` 和启动流程测试替身
  - 验证：模拟受保护、未保护应用启动，并检查认证判断结果
  - 结果：已完成，等待本机编译验证
- [x] T015 评估所需的 macOS 权限和失败处理
  - 交付：`AccessibilityPermissionChecker` 和 `docs/PLATFORM_LIMITS.md`
  - 验证：编译原生权限检查器，记录 NSWorkspace、辅助功能和 Endpoint Security 的边界
  - 结果：已完成。系统级拦截仍需单独的 System Extension 方案

## 阶段 5：验证和交付

- [x] T016 完成一次全量编译和测试
  - 交付：Debug 编译和测试结果
  - 验证：运行 `swift build`，并运行已编译的 `MacAppLockTests.xctest`
  - 结果：编译成功，9 个测试全部通过

- [x] T017 编写手动验收清单
  - 交付：`docs/MANUAL_TEST_PLAN.md`
  - 验证：清单覆盖列表、密码、错误、辅助功能和启动监听边界
  - 结果：已完成
- [x] T018 记录已知限制和后续任务
  - 交付：`docs/PLATFORM_LIMITS.md`、`docs/MANUAL_TEST_PLAN.md`
  - 验证：记录启动通知覆盖范围、辅助功能权限和 Endpoint Security 依赖
  - 结果：已完成。后续若要实现强制拦截，需要单独设计 System Extension

## 阶段 6：独立运行

- [x] T019 创建无需 Xcode 的 macOS App 打包脚本
  - 交付：`Scripts/package_app.sh`、`Resources/MacAppLock-Info.plist`
  - 验证：Release 编译、创建 `.app`、本地签名
  - 结果：已完成，`dist/MacAppLock.app` 已生成，签名验证通过

- [x] T020 编写独立运行和登录启动说明
  - 交付：`docs/RUN_WITHOUT_XCODE.md`
  - 验证：说明 Finder 启动、`open` 启动和登录项配置
  - 结果：已完成

- [x] T021 设置锁图标并接入应用包
  - 交付：`Resources/AppIcon.svg`、`docs/ICON_SOURCE.md`、`AppIcon.icns` 打包流程
  - 验证：生成 `.icns`，写入应用包并通过签名检查
  - 结果：已完成，`AppIcon.icns` 已生成并通过签名检查

- [x] T022 添加菜单栏后台入口
  - 交付：`MenuBarExtra`、后台启动监听和重新打开主窗口操作
  - 验证：Release 编译成功，应用包签名通过
  - 结果：已完成，登录后自动启动继续通过系统登录项配置

- [x] T023 接入认证弹窗和 Touch ID 回退
  - 交付：`AppRuntime`、`AuthenticationPromptView`、`BiometricAuthenticationService`
  - 验证：Debug/Release 编译，模拟测试覆盖密码回退逻辑
  - 结果：已完成，10 个测试通过，Release App 已启动验证

- [x] T024 接入登录后自动启动开关
  - 交付：`LaunchAtLoginService` 和菜单栏开关
  - 验证：Release 编译通过，使用 `SMAppService.mainApp` 注册或取消注册
  - 结果：已完成

- [x] T025 迁移旧 AppLock 的认证能力并清理旧入口
  - 交付：Touch ID、密码弹窗、受保护应用重启流程和旧项目归档
  - 验证：10 个自动化测试通过，Release App 已生成并签名，Photos 实际启动后未留下运行进程
  - 结果：旧 `AppLock` 源码和 Xcode 工程已从原工作区移出，备份位于 `/private/tmp/MacAppLock-legacy-2026-12-03/`

- [x] T026 修复后台模式下认证窗口不出现的问题
  - 交付：独立的 `authentication` Window 场景和菜单栏唤起逻辑
  - 验证：Release 编译，受保护 App 启动后终止路径仍保留
  - 结果：已完成，改为独立 AppKit 窗口控制器，避免依赖菜单栏弹出层

- [x] T027 补齐应用激活检测
  - 交付：启动通知、激活通知、新进程和前台应用轮询
  - 验证：10 个测试通过，避免依赖单一 Launch Services 通知
  - 结果：已完成，10 个测试通过，最终 App 已重新打包并签名

- [x] T028 修复认证窗口竞争和后台呈现
  - 交付：独立 AppKit 认证窗口、先呈现后终止顺序、后台检测定时器
  - 验证：10 个测试通过，Release App 启动成功
  - 结果：已完成。当前自动化桌面没有真实前台切换能力，需在用户桌面点击一次受保护 App 完成最终视觉验收

- [x] T029 修复认证后重复验证
  - 交付：认证成功后保持应用解锁状态，直到该应用真正终止；终止通知到达后自动清除状态
  - 验证：11 个自动化测试通过；并发读写状态已加线程保护；Release App 重新打包并通过签名检查
  - 结果：已完成。重复激活同一个已认证应用不会再次弹出密码窗口；应用退出后下一次启动仍会重新验证

- [x] T030 实现 v0.2 锁定策略和稳定识别
  - 交付：认证有效期、锁屏/睡眠后清除解锁状态、Bundle ID 识别、密码错误递增等待、辅助功能权限引导
  - 验证：16 个 Swift 测试通过，覆盖有效期、系统休眠通知、Bundle ID 和退避等待
  - 结果：已完成，`0.2.0` Release App 已生成并通过签名检查

- [x] T031 优化为菜单栏常驻工具并评估系统级内置化
  - 交付：隐藏 Dock 图标的后台运行模式、系统工具形态说明、Endpoint Security System Extension 架构评估
  - 验证：检查 `LSUIElement`、菜单栏入口、登录启动 API 和平台限制文档
  - 结果：已完成。当前版本可作为 `/Applications` 中的菜单栏后台工具运行，系统级执行前拦截仍需 Apple entitlement、签名、公证和用户授权

- [x] T032 增加受验证的保护管理、全局快捷键与通用设置
  - 交付：选中后移除保护并验证身份、首次设置密码验证、全局窗口与保护快捷键、可隐藏菜单栏图标、列表外观和三种登录启动模式。
  - 验证：2026-12-30，`swift test --disable-sandbox` 通过 31 项测试。默认 Release 构建在沙盒内运行 dsymutil 时受限，改用 `swift build --disable-sandbox -c release -debug-info-format none` 成功。沿用原图标打包 0.3.0，`plutil -lint` 和 `codesign --verify --deep --strict` 均通过。
  - 结果：本地构建完成。真实 Touch ID、全局快捷键和注销登录场景仍待桌面验收，见 `docs/MANUAL_TEST_PLAN.md`。

- [x] T033 对照 0.3.0 实现整理中英文 README、使用指南与验证记录，准备同步 GitHub 主分支。
  - 验证：2026-12-30，`swift test --disable-sandbox` 通过 31 项测试，`swift build -c release`、`plutil -lint`、已安装应用的 `codesign --verify --deep --strict` 与 `git diff --check` 均通过。
  - 结果：中英文 README 和 docs 的 40 个相对链接均有效，已标明手动验收范围。

- [x] T034 优化 GitHub Actions 构建机选择、通用包验证和重复发布检查。
  - 交付：默认 Intel 构建机，可切换 Apple 芯片队列。CI 和标签发布均测试、打包并验证双架构，发布前查重并校验版本。
  - 验证：2026-12-30，`swift test --disable-sandbox` 31 项通过，`./Scripts/package_app.sh --universal`、`lipo -archs`、`codesign --verify --deep --strict`、`unzip -tq` 通过。模拟已有版本、新版本、查询失败和标签不匹配，结果符合预期。
  - 范围：本地 Swift 测试在 arm64 上运行。保留 v0.3.0 的原始标签和下载文件。
  - 云端验证：Intel 队列成功分配构建机，但默认 Xcode 16.4 的 Swift 6.1.2 编译器在运行 `swift test` 时崩溃。改用该镜像预装的 Xcode 26.3。
  - Xcode 26.3 复现同一问题，IRGen 日志定位到 `GeneralSettingsView` 的 `LoginMode` 回调。使用显式闭包调用原来的 `changeLogin`，保留验证流程。

- [x] T035 简化首次安装说明，区分运行成品与从源码构建的要求。
  - 验证：2026-12-30，在独立 Command Line Tools 的 Swift 6.4.2 下，默认 macOS 27.2 SDK 缺少 SwiftUIMacros。仅对打包命令指定 `SDKROOT` 为本机 26.5 SDK，`./Scripts/package_app.sh` 构建和签名验证通过。
  - 结果：中英文 README 优先显示下载入口和架构限制，源码构建与 Xcode 调试说明独立列出。
