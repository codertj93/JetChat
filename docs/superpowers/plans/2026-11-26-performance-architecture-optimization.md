# JetChat 性能与架构优化实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 在不改变现有业务行为的前提下，降低数据库查询、列表刷新、图片解码、朋友圈解析和生命周期回调中的主线程与重复计算开销，并补齐关键路径的工程化日志、缓存和测试。

**Architecture:** 保留现有 UIKit + MVVM + RxSwift + IGListKit 架构，以局部职责抽离为主：数据查询改为批量/聚合查询，聊天列表使用稳定增量更新和布局缓存，朋友圈使用异步加载状态机，日志统一进入 OSLog。Widget 只保留静态配置，不在业务刷新路径中重复请求时间线。

**Tech Stack:** Swift 5、UIKit、MVVM、RxSwift、WCDB.swift、IGListKit、Kingfisher、WidgetKit、XCTest。

**Spec:** 用户本轮要求“整体优化、性能优先、符合大厂代码逻辑架构、认真处理注释和所有细节”。本计划以当前 `master` 分支的源码审计结果为依据。

## Global Constraints

- 最低系统版本保持 iOS 17.6，不引入与部署目标不兼容的 API。
- 所有新增或修改的代码注释、API 文档和 TODO/FIXME 使用中文。
- 不提交 `Pods/`、`DerivedData/`、`xcuserdata/`、签名凭据或本地模拟器数据。
- 不改变消息、会话、朋友圈、主题和 Widget 的既有用户可见行为。
- 每个任务必须通过对应测试，最终必须通过模拟器构建和完整测试套件。
- 延续现有 MVVM、RxSwift 和 IGListKit 约定，不进行无收益的全量重写。

---

### Task 1: 结构化日志与生命周期去重

**Files:**
- Modify: `JetChat/FY-IMChat/Classes/Common/AppCommon.swift`
- Modify: `JetChat/FY-IMChat/Classes/AppDelegate/AppDelegate.swift`
- Modify: `JetChat/FY-IMChat/Classes/AppDelegate/AppDelegate+Utils.swift`
- Modify: `JetChat/FY-IMChat/Classes/AppDelegate/SceneDelegate.swift`
- Modify: `JetChat/FY-IMChat/Classes/Utilites/FileSizeManager/FYUserDefaultManager.swift`

**Interfaces:**
- Produces: `fyLogError(_:)`, `fyLogInfo(_:)`, `fyLogDebug(_:)`，统一输出到 `OSLog`。
- Produces: `AppDelegate.reloadWidgetData(force:)`，用于合并重复的 Widget 时间线刷新。

- [x] **Step 1: 将 `printLog` 改为 OSLog 兜底实现**

在 `AppCommon.swift` 增加 `Logger`，保留现有 `printLog` 调用兼容层，并新增分级日志函数。

- [x] **Step 2: 移除 App 与 Scene 生命周期中的重复 Widget 刷新**

`AppDelegate` 只负责启动和深链；前台/后台切换由 `SceneDelegate` 统一刷新 Widget。

- [x] **Step 3: 移除无调用路径的毛玻璃辅助代码**

删除 `addWindowVisualEffect`、`removeWindowVisualEffect` 和对应懒加载属性。

- [x] **Step 4: 移除 UserDefaults 中阻塞式 `synchronize()`**

保留必要的持久化写入，依赖系统自动调度落盘。

- [x] **Step 5: 运行单元测试**

Run: `xcodebuild test -workspace JetChat/FY-IMChat.xcworkspace -scheme FY-IMChat -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`

Expected: 全部测试通过。

---

### Task 2: 数据库批量查询与未读聚合

**Files:**
- Modify: `JetChat/FY-IMChat/Classes/Utilites/DataBase/WCDataBaseManager.swift`
- Modify: `JetChat/FY-IMChat/Classes/Utilites/DataBase/WCDBManager/DBQuery/FYDBQueryHelper.swift`

**Interfaces:**
- Produces: `WCDataBaseManager.sum(table:column:) -> Int`
- Replaces: `qureyFromLastSesstions()` 中的逐会话 N+1 查询。
- Replaces: `queryFromSesstionsUnReadCount()` 中的全表对象解码。

- [x] **Step 1: 为 WCDB 增加整数聚合入口**

使用 `getValue(on:fromTable:where:)` 执行 `SUM`，异常统一记录日志并返回零。

- [x] **Step 2: 会话列表改为两次批量查询**

一次读取全部会话实体，一次读取 `sessionTable` 快照，通过字典完成内存关联，再按时间倒序。

- [x] **Step 3: 未读总数改为数据库聚合**

直接对 `chatTable.unReadCount` 求和，避免加载所有聊天对象。

- [x] **Step 4: 运行构建与测试**

Run: 同一 `xcodebuild test` 命令。

Expected: 构建和测试通过，会话列表和角标行为不变。

---

### Task 3: 聊天列表增量刷新与布局缓存

**Files:**
- Add: `JetChat/FY-IMChat/Classes/MainModule/ChatRoom/View/FYMessageRowLayout.swift`
- Modify: `JetChat/FY-IMChat.xcodeproj/project.pbxproj`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/ChatRoom/Controller/FYChatBaseViewController.swift`
- Test: `JetChat/FY-IMChatTests/FY_IMChatTests.swift`

**Interfaces:**
- Produces: `FYMessageRowLayout.rowHeight(for:availableWidth:) -> CGFloat`
- Produces: `FYMessageRowLayout.clearCache()`
- The cache key includes message identity, text, send type, media URL, and width bucket.

- [x] **Step 1: 先添加布局缓存测试**

测试同一输入返回稳定高度，宽度变化后返回新宽度对应的结果，媒体消息仍复用 `FYMediaLayout`。

- [x] **Step 2: 运行测试确认失败**

Expected: `FYMessageRowLayout` 尚不存在，编译失败。

- [x] **Step 3: 实现有界 NSCache 布局缓存**

文本高度使用确定性 `boundingRect` 计算，缓存使用不可变字符串 key，避免无限增长。

- [x] **Step 4: 消息追加改为单行插入**

新消息只执行 `insertRows`，随后滚动到底部；仅在首次加载或宽度变化时整表重载。

- [x] **Step 5: 历史消息查询移出主线程**

数据库读取在后台队列执行，主线程只接收不可变数组并更新 UI。

- [x] **Step 6: 运行测试**

Expected: 新测试和既有测试全部通过。

---

### Task 4: 朋友圈异步加载与分页状态机

**Files:**
- Add: `JetChat/FY-IMChat/Classes/MainModule/Moments/Service/FYMomentFeedLoader.swift`
- Modify: `JetChat/FY-IMChat.xcodeproj/project.pbxproj`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/Moments/FYMomentsViewController.swift`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/Moments/Model/FYMomentInfo.swift`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/Moments/Sections/FYMomentBindingSection.swift`
- Test: `JetChat/FY-IMChatTests/FY_IMChatTests.swift`

**Interfaces:**
- Produces: `FYMomentFeedLoader.load(resource:) async throws -> [FYMomentInfo]`
- Controller state: `isLoadingMoments`、`hasReachedLastPage`，用于阻止并发加载和重复分页。

- [x] **Step 1: 添加加载器测试**

验证 `moments1.json` 可以加载且数量大于零，未知资源返回明确错误。

- [x] **Step 2: 实现后台读取和解析**

文件读取、JSON 解析和 HandyJSON 映射均在后台任务执行，主线程只做对象 ID 分配和 IGListKit 更新。

- [x] **Step 3: 下拉刷新替换第一页**

刷新时移除旧对象并重新加载 `moments1`，避免重复追加。

- [x] **Step 4: 上拉加载只执行一次**

加载 `moments2` 后进入 `hasReachedLastPage`，后续上拉直接结束刷新。

- [x] **Step 5: 缓存朋友圈派生布局**

缓存图片拆分结果、文本行数、文本高度和评论高度，减少滚动期间重复 `CTLine` 与字符串拆分。

- [x] **Step 6: 移除 section 的隐式解包模型**

将 `momentInfo: FYMomentInfo!` 改为可选并在安全位置读取，消除异常数据导致的 Crash。

- [x] **Step 7: 运行测试**

Expected: 加载器测试和既有测试全部通过。

---

### Task 5: 图片、时间格式与 Widget 刷新细节优化

**Files:**
- Modify: `JetChat/FY-IMChat/Classes/Extensions/UIKit/UIImageView+Kingfisher.swift`
- Modify: `JetChat/FY-IMChat/Classes/Extensions/Strings/String+Date.swift`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/ChatRoom/ViewModel/FYMessageViewModel.swift`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/ChatRoom/View/FYMessageBaseCell.swift`
- Modify: `JetChat/FY-IMChat/Classes/MainModule/ChatRoom/Controller/FYMessageForwardViewController.swift`
- Modify: `JetChat/JetChatWidget/JetChatWidget.swift`

**Interfaces:**
- Produces: `Date.fyTimestampString`
- Produces: Kingfisher 固定尺寸降采样选项，按头像/内容语义选择目标尺寸。

- [x] **Step 1: 增加共享日期格式器**

消息发送时间不再每次构造 `DateFormatter`。

- [x] **Step 2: 为图片加载加入降采样**

头像按小尺寸解码，内容图片按当前视图目标尺寸解码，降低峰值内存。

- [x] **Step 3: Widget 只刷新目标 kind**

移除 `reloadAllTimelines()` 与 `reloadTimelines(ofKind:)` 的重复调用。

- [x] **Step 4: 运行完整测试**

Expected: 全部测试通过。

---

### Task 6: 最终工程验证与文档更新

**Files:**
- Modify: `README.md`

**Interfaces:**
- No new API.

- [x] **Step 1: 运行静态分析**

Run: `xcodebuild analyze -workspace JetChat/FY-IMChat.xcworkspace -scheme FY-IMChat -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`

Expected: 无新增编译错误。

- [x] **Step 2: 运行完整测试**

Run: 同一 `xcodebuild test` 命令。

Expected: 全部测试通过。

- [x] **Step 3: 检查工程目录和 Git 状态**

确认无新增 `DerivedData/`、`xcuserdata/`、`.DS_Store` 或模拟器数据进入版本控制。

- [x] **Step 4: 更新 README 的性能与架构说明**

记录数据库批量查询、聊天增量刷新、朋友圈异步加载、图片降采样和 OSLog 约束。

## 实施结果

- iPhone 17 Pro Debug 构建通过。
- Release 模拟器构建通过。
- 单元测试与 UI 测试共 12 项通过，覆盖聊天发送、朋友圈加载与滚动、布局缓存和资源错误处理。
- iPhone Duo 完整编译和启动通过；10 项单元测试通过，2 项双屏 UI 自动化按明确原因跳过。
- Xcode 静态分析无手写项目源码 analyzer 问题；仅保留 R.swift 生成代码的弃用提示。
- iPhone 17 Pro 启动流程 memgraph 检查结果为 0 leaks / 0 bytes。
