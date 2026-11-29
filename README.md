<div align=center><img src="ScreenShot/JetChatSmall.png" width="914" height="162" /></div>

# JetChat

JetChat 是一款采用 Swift 5 构建的现代化 iOS 即时通讯应用，全面采用 Clean Architecture + RxSwift + MVVM 单向数据流架构，提供高性能会话单聊、群聊、朋友圈、主题换肤、中英文多语言热切换与 Widget 桌面组件。

![Platform](https://img.shields.io/badge/platform-iOS-blue)
![Language](https://img.shields.io/badge/language-Swift%205-orange)
![Minimum](https://img.shields.io/badge/iOS-17.6%2B-black)
![IDE](https://img.shields.io/badge/Xcode-27-blue)
![License](https://img.shields.io/badge/license-MIT-green)

---

## 核心功能

- **高性能即时通讯**：单聊、群聊、会话列表、确定性消息投递状态机（`MessageDeliveryState`）、5 分钟时间聚合折叠、文本与多媒体行高 `NSCache` 预排版缓存（`MessageRowLayout` / `MediaLayout`）及零闪烁底部键盘/表情/更多面板切换。
- **多媒体消息**：文字、自定义图文表情混排、高清图片预览与视频播放，支持长按弹出 ActionSheet 保存到本地相册。
- **朋友圈**：基于 `IGListKit` 数据驱动的动态图文、点赞、评论交互、九宫格图片浏览与防越界安全排版。
- **本地存储与数据映射**：基于 `WCDB.swift` 的响应式本地数据仓储（Repository）与 `SmartCodable` 高性能模型解析。
- **设计系统与换肤**：基于 `SwiftTheme` 的日间、夜间及跟随系统主题（真实映射系统明暗两套主题配色），支持悬浮胶囊 TabBar 与可拖拽吸附 FPS 监控面板。
- **多语言国际化**：117 项规范化英文语义 Key（`AppStrings` / `L10n`），全面覆盖简体中文（`zh-Hans`）与英文（`en`）运行时无缝热切换（不重置根控制器）。
- **小组件与多端适配**：WidgetKit 桌面组件（App Groups 数据共享与深度链接直达），完美适配 iPhone 与 iPhone Duo 双屏折叠展开态。

---

## 架构与技术栈

| 层次 / 模块 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| **架构模式** | Clean Architecture + MVVM | 严格分层：Application / Core / Domain / Data / DesignSystem / Features |
| **响应式驱动** | RxSwift、RxCocoa、RxRelay | 统一 `ViewModelType` (`Input` / `Output`) 规范，单向数据流解耦 |
| **本地持久化** | WCDB.swift、SQLite | 响应式数据仓储层，批量读取、会话快照同步与聚合优化 |
| **数据解析** | SmartCodable | 强类型 JSON 模型序列化与容错映射 |
| **界面与富文本** | UIKit、SnapKit、IGListKit、AttributedString | Auto Layout 弹性布局、朋友圈流式差分排版与图文混排缓存 |
| **图片缓存** | Kingfisher | 网络与本地图片多级缓存、后台解码与内存降采样 |
| **媒体预览与选择** | JXPhotoBrowser、ZLPhotoBrowser | 高清图片/视频缩放转场浏览器与相册选择器，接入 ActionSheet 长按保存 |
| **交互组件库** | JTHUD (JTProgressHUD)、BottomPopup、ActionSheet、FastGridListView、NavPopupListMenu | 纯 Swift 自研原生 HUD 提示框（完整替代并移除 MBProgressHUD）、统一主题感知的自定义轻量级弹窗、菜单与表单行组件 |
| **日志与诊断** | Apple OSLog (AppLogger) | 生产级低开销结构化日志系统 |

---

## 运行环境

- iOS 17.6+
- Xcode 27+
- CocoaPods 1.12+
- Swift 5

---

## 安装与快速开始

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

## 工程目录结构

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
│   │   ├── DesignSystem/             # 设计令牌 (DesignTokens)、明暗主题 (ThemeCenter) 与通用 UI 组件库
│   │   ├── Features/                 # 业务模块 (Chat, Contacts, Conversation, Groups, Main, Moments, Profile, Scanner, Settings)
│   │   └── Resources/                # 多语言国际化 (AppStrings / Localizable.strings)、表情包与本地媒体资源
│   ├── Assets.xcassets/              # App 图标与静态图片资源
│   ├── Info.plist                    # 应用配置清单
│   └── JetChat.entitlements          # 主 App 签名凭据 (App Groups)
├── JetChatWidget/                    # iOS 桌面小组件扩展 (WidgetKit)
│   └── JetChatWidgetExtension.entitlements
├── JetChatTests/                     # 单元测试 (覆盖 ViewModel、DB 仓储、预排版引擎、多语言与设计系统)
├── JetChatUITests/                   # UI 自动化端到端测试
└── Podfile                           # CocoaPods 依赖定义
```

---

## 自动化测试

```bash
# 运行单元测试（38 项全量用例）
xcodebuild test \
  -workspace JetChat/JetChat.xcworkspace \
  -scheme JetChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:JetChatTests

# 运行 UI 自动化端到端测试（2 项核心流用例）
xcodebuild test \
  -workspace JetChat/JetChat.xcworkspace \
  -scheme JetChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:JetChatUITests
```

---

## 界面截图

| 聊天界面 | 朋友圈 | 夜间主题 | 白天主题 |
| :---: | :---: | :---: | :---: |
| ![聊天](ScreenShot/JetChat.gif) | ![朋友圈](ScreenShot/Moments.png) | ![夜间模式](ScreenShot/DarkTheme.png) | ![白天模式](ScreenShot/LightTheme.png) |

### 桌面小组件 (Widget)

Widget 基于 App Groups 同步最近聊天，支持小号与中号卡片规格，锁屏状态下保护隐私内容，点击支持 `jetchat://chat?chatId=<id>` 深度链接直达目标会话。

<table>
  <tr>
    <th align="center">小号与中号组件</th>
    <th align="center">点击直达聊天</th>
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

全面支持 iPhone Duo 闭合折叠态与展开双屏态的动态窗口自适应与流式布局重绘。

<table>
  <tr>
    <th align="center">闭合态 (Closed)</th>
    <th align="center">展开态 (Expanded)</th>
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

## License

本项目基于 [MIT License](LICENSE) 协议开源。
