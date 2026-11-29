<p align="center">
  <a href="https://github.com/codertj93/JetChat">
    <img src="ScreenShot/JetChatBanner.png" alt="JetChat Banner" width="100%" />
  </a>
</p>
<p align="center">
  <strong>基于 Swift 5 与 Clean Architecture 构建的 iOS 即时通讯简仿项目</strong>
  <br />
  <sub>即时通讯基础功能 • Clean Architecture 分层 • RxSwift + MVVM • WCDB 本地存储 • 纯 Swift 自研 JTHUD • WidgetKit 小组件</sub>
</p>


<p align="center">
  <a href="https://developer.apple.com/ios/"><img src="https://img.shields.io/badge/Platform-iOS%2017.6%2B-007AFF?style=flat-square&logo=apple&logoColor=white" alt="Platform" /></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-5.10-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" /></a>
  <a href="https://developer.apple.com/xcode/"><img src="https://img.shields.io/badge/Xcode-16%2B-1575F9?style=flat-square&logo=xcode&logoColor=white" alt="Xcode" /></a>
  <a href="#%EF%B8%8F-架构设计与技术栈"><img src="https://img.shields.io/badge/Architecture-Clean%20%2B%20MVVM-8B5CF6?style=flat-square" alt="Architecture" /></a>
  <a href="#-纯-swift-自研原生-jthud-提示组件"><img src="https://img.shields.io/badge/HUD-Pure%20Swift%20JTHUD-10B981?style=flat-square" alt="JTHUD" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-34D399?style=flat-square" alt="License" /></a>
  <a href="#-自动化测试"><img src="https://img.shields.io/badge/Tests-40%2F40%20Passed-success?style=flat-square" alt="Tests" /></a>
</p>

<p align="center">
  <a href="#-功能特性">✨ 功能特性</a> •
  <a href="#%EF%B8%8F-架构设计与技术栈">🏛️ 架构设计</a> •
  <a href="#-纯-swift-自研原生-jthud-提示组件">🚀 原生 JTHUD</a> •
  <a href="#-快速开始">📦 快速开始</a> •
  <a href="#-工程目录结构">📂 工程结构</a> •
  <a href="#-界面展示">📱 界面展示</a> •
  <a href="#-自动化测试">🧪 自动化测试</a>
</p>

---

## ✨ 功能特性

- 💬 **即时通讯基础体验**：支持单聊、群聊、会话列表展示，包含消息投递状态流转、5 分钟时间聚合折叠、行高预排版缓存（`MessageRowLayout` / `MediaLayout`）以及底部输入框/表情/更多面板平滑切换。
- 📸 **多媒体消息展示**：支持文字、自定义图文表情混排、图片预览与本地视频播放，长按支持保存到系统相册。
- 🌐 **朋友圈动态与互动**：基于 `IGListKit` 数据驱动展示图文动态、点赞与评论交互、九宫格图片浏览与防越界安全排版。
- 🚀 **纯 Swift 自研原生 JTHUD 提示组件**：彻底弃用并移除 `MBProgressHUD`，零第三方依赖，支持加载环、成功/失败/信息提示、Toast 气泡、明暗模式感知、横竖屏自适应与纯 Swift 链式 API。
- 🗄️ **本地持久化存储**：基于 `WCDB.swift` 与 `SmartCodable` 实现本地会话与消息的读写与缓存同步。
- 🎨 **主题换肤与暗黑适配**：基于 `SwiftTheme` 支持浅色、深色及跟随系统主题切换，包含悬浮胶囊 TabBar 与实时 FPS 调试监控浮窗。
- 🌍 **中英文多语言配置**：包含 117 项规范化多语言 Key（`AppStrings` / `L10n`），覆盖简体中文（`zh-Hans`）与英文（`en`）运行时热切换。
- 📱 **小组件与多端适配**：包含 WidgetKit 桌面小组件（支持 App Groups 数据共享与深度链接直达会话），适配 iPhone 灵动岛 (Dynamic Island) 以及 iPhone Duo 双屏折叠展开态。

---

## 🏛️ 架构设计与技术栈

JetChat 是一个面向 iOS 开发者的微信即时通讯简仿与架构学习实践项目，主要用于探索 **Clean Architecture + RxSwift + MVVM** 单向数据流在实际业务中的分层实践，力求各模块职责明确，业务逻辑与视图表现解耦。

```
┌────────────────────────────────────────────────────────┐
│                   Features UI Layer                    │
│   (Chat, Contacts, Conversation, Moments, Settings)   │
└───────────────────────────┬────────────────────────────┘
                            │ (Input / Output 绑定)
┌───────────────────────────▼────────────────────────────┐
│                    ViewModels Layer                    │
│     (ViewModelType, RxSwift / RxCocoa, State Machine)  │
└───────────────────────────┬────────────────────────────┘
                            │ (调用用例 / 仓储协议)
┌───────────────────────────▼────────────────────────────┐
│                   Domain Core Layer                    │
│    (Business Entities, Repository Protocols, UseCases) │
└───────────────────────────┬────────────────────────────┘
                            │ (实现接口与数据持久化)
┌───────────────────────────▼────────────────────────────┐
│                   Data Storage Layer                   │
│      (WCDB.swift, SmartCodable, Cache Engine, R.swift) │
└────────────────────────────────────────────────────────┘
```

### 核心技术栈清单

| 层次 / 模块 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| **架构模式** | Clean Architecture + MVVM | 严格分层：Application / Core / Domain / Data / DesignSystem / Features |
| **响应式驱动** | RxSwift、RxCocoa、RxRelay | 统一 `ViewModelType` (`Input` / `Output`) 规范，单向数据流解耦 |
| **本地持久化** | WCDB.swift、SQLite | 响应式数据仓储层，处理本地读写、会话快照同步与基础聚合 |
| **数据解析** | SmartCodable | 强类型 JSON 模型序列化与容错映射 |
| **界面与富文本** | UIKit、SnapKit、IGListKit、AttributedString | Auto Layout 弹性布局、朋友圈流式差分排版与图文混排缓存 |
| **图片缓存** | Kingfisher | 网络与本地图片多级缓存、后台解码与内存降采样 |
| **媒体预览与选择** | JXPhotoBrowser、ZLPhotoBrowser | 图片/视频缩放转场浏览器与相册选择器，接入 ActionSheet 长按保存 |
| **交互组件库** | JTHUD (JTProgressHUD)、BottomPopup、ActionSheet、FastGridListView | 纯 Swift 自研原生 HUD 提示框（完整替代 MBProgressHUD）、自定义轻量级弹窗与菜单 |
| **设计系统与换肤** | SwiftTheme、DesignTokens | 规范化颜色令牌、暗黑模式系统同步与主题热切换 |
| **国际化方案** | AppStrings (L10n)、Localizable.strings | 117 项纯语义 Key 双语无缝热切换 |
| **日志与诊断** | Apple OSLog (AppLogger) | 基于 Apple 原生 OSLog 的轻量统一结构化日志封装 |

---

## 🚀 纯 Swift 自研原生 JTHUD 提示组件

JetChat 在重构过程中完全弃用了传统的 Objective-C 库 `MBProgressHUD`，使用 100% 纯 Swift 实现了轻量、好用的原生提示组件 **JTHUD**。

- **零外部依赖**：仅基于原生 `UIKit` 打造，轻量实用，无需任何第三方 Pod 依赖，可直接迁移至其他项目使用。
- **现代化布局与适配**：采用 Auto Layout 弹性布局，严格对齐 `safeAreaLayoutGuide`，支持横竖屏旋转、灵动岛 (Dynamic Island)、刘海屏与键盘升降避让。
- **iOS 17+ 现代规范**：采用 `UIButton.Configuration` 与 `registerForTraitChanges`，全面消除了所有过时 API 警告，编译 **0 Warning**。
- **直观易用的 API**：

```swift
// 1. 展示加载状态指示器
JTHUD.showLoading(status: "正在加载中...")

// 2. 展示成功/失败/信息反馈
JTHUD.showSuccess(status: "发送成功")
JTHUD.showError(status: "网络连接失败")
JTHUD.showInfo(status: "请先开启麦克风权限")

// 3. 简易轻提示 (Toast)
JTHUD.showToast("已复制到剪贴板")

// 4. 控制与隐藏
JTHUD.dismiss()
```

---

## 📦 快速开始

### 运行环境要求

- **iOS 17.6+**
- **Xcode 16.0+**
- **CocoaPods 1.12+**
- **Swift 5.10+**

### 安装步骤

```bash
# 1. 克隆代码仓库
git clone https://github.com/codertj93/JetChat.git
cd JetChat/JetChat

# 2. 安装 CocoaPods 依赖
pod install

# 3. 打开 Xcode 工作区（请务必打开 .xcworkspace）
open JetChat.xcworkspace
```

---

## 📂 工程目录结构

```text
JetChat/
├── JetChat.xcworkspace               # Xcode 主工作区
├── JetChat.xcodeproj                 # Xcode 工程配置文件
├── JetChat/                          # 主 App 源码目录
│   ├── App/
│   │   ├── Application/              # AppDelegate / SceneDelegate 生命周期与全局初始化
│   │   ├── Core/                     # 架构基类 (BaseViewController/BaseViewModel)、DI 容器、Extensions、OSLog、通用工具
│   │   ├── Domain/                   # 纯 Swift 业务实体 (Contact/Conversation/Message/Moment) 与仓储协议
│   │   ├── Data/                     # WCDB 数据库管理、RecordMappers 与仓储实现 (DataRepositories)
│   │   ├── DesignSystem/             # 设计令牌 (DesignTokens)、明暗主题 (ThemeCenter) 与自研 JTHUD
│   │   │   └── Components/
│   │   │       └── HUDProgress/      # 纯 Swift 自研原生 JTHUD 框架核心与素材
│   │   ├── Features/                 # 核心业务模块 (Chat, Contacts, Conversation, Groups, Main, Moments, Profile, Scanner, Settings)
│   │   └── Resources/                # 国际化配置 (AppStrings / Localizable.strings)、表情包与媒体资源
│   ├── Assets.xcassets/              # AppIcon 与静态图片资源
│   ├── Info.plist                    # 应用配置清单
│   └── JetChat.entitlements          # 主 App 签名凭据 (App Groups)
├── JetChatWidget/                    # iOS 桌面小组件扩展 (WidgetKit)
│   └── JetChatWidgetExtension.entitlements
├── JetChatTests/                     # 单元测试套件 (覆盖 ViewModel、DB 仓储、预排版引擎、多语言与设计系统)
├── JetChatUITests/                   # UI 自动化端到端测试套件
└── Podfile                           # CocoaPods 依赖定义
```

---

## 🧪 自动化测试

项目中包含针对核心业务 ViewModel、数据存储、排版计算与界面的自动化测试：

```bash
# 运行单元测试（38 项用例全部通过，覆盖核心 ViewModel、数据层与排版引擎）
xcodebuild test \
  -workspace JetChat/JetChat.xcworkspace \
  -scheme JetChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:JetChatTests

# 运行 UI 自动化端到端测试（2 项端到端流程全部通过）
xcodebuild test \
  -workspace JetChat/JetChat.xcworkspace \
  -scheme JetChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:JetChatUITests
```

---

## 📱 界面展示

| 聊天会话 | 朋友圈流 | 夜间深色模式 | 日间浅色模式 |
| :---: | :---: | :---: | :---: |
| <img src="ScreenShot/JetChat.gif" width="220" alt="聊天界面" /> | <img src="ScreenShot/Moments.png" width="220" alt="朋友圈" /> | <img src="ScreenShot/DarkTheme.png" width="220" alt="夜间模式" /> | <img src="ScreenShot/LightTheme.png" width="220" alt="白天模式" /> |

### 桌面小组件 (WidgetKit)

Widget 基于 App Groups 同步最近聊天会话，支持小号与中号规格卡片，在锁屏下保护隐私内容，支持通过 `jetchat://chat?chatId=<id>` 深度链接直达目标会话。

<table>
  <tr>
    <th align="center">小号与中号组件</th>
    <th align="center">点击组件直达会话</th>
  </tr>
  <tr>
    <td align="center">
      <img src="ScreenShot/WidgetHome.png" width="240" alt="iPhone Widget 小号与中号组件" />
    </td>
    <td align="center">
      <img src="ScreenShot/WidgetChat.png" width="240" alt="点击 Widget 后直达会话" />
    </td>
  </tr>
</table>

### iPhone Duo 双屏折叠适配

支持 iPhone Duo 闭合折叠态与展开双屏态的动态窗口自适应与流式布局重绘。

<table>
  <tr>
    <th align="center">闭合折叠态 (Closed)</th>
    <th align="center">展开双屏态 (Expanded)</th>
  </tr>
  <tr>
    <td align="center">
      <img src="ScreenShot/DuoClosed.jpg" width="240" alt="iPhone Duo 闭合态" />
    </td>
    <td align="center">
      <img src="ScreenShot/DuoExpanded.jpg" width="480" alt="iPhone Duo 展开态" />
    </td>
  </tr>
</table>

---

## 📄 License

本项目基于 [MIT License](LICENSE) 协议开源，供 iOS 开发者学习交流与实践参考。
