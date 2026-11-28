<div align=center><img src="ScreenShot/JetChatSmall.png" width="914" height="162" /></div>

# JetChat

JetChat 是一款采用 Swift 5 构建的现代化 iOS 即时通讯应用，全面采用 Clean Architecture + RxSwift + MVVM-C 单向数据流架构，提供会话单聊、群聊、朋友圈、主题换肤、多语言切换与 Widget 桌面组件。

![Platform](https://img.shields.io/badge/platform-iOS-blue)
![Language](https://img.shields.io/badge/language-Swift%205-orange)
![Minimum](https://img.shields.io/badge/iOS-17.6%2B-black)
![IDE](https://img.shields.io/badge/Xcode-27-blue)
![License](https://img.shields.io/badge/license-MIT-green)

---

## 核心功能

- **即时通讯**：单聊、群聊、会话列表、消息增量刷新与未读角标响应式统计。
- **多媒体消息**：文字、自定义表情、高清图片预览与视频播放，支持长按弹出 ActionSheet 保存到本地相册。
- **朋友圈**：动态图文、点赞、评论交互、九宫格图片浏览与防越界安全排版。
- **本地存储**：基于 WCDB.swift 的响应式本地数据仓储（Repository）与单向数据流。
- **设计系统与换肤**：基于 SwiftTheme 的日间、夜间及跟随系统主题，支持悬浮胶囊 TabBar 与可拖拽吸附 FPS 监控面板。
- **多语言适配**：规范化英文语义 Key，支持简体中文与英文运行时无缝切换（不重置根控制器）。
- **小组件与多端适配**：WidgetKit 桌面组件（App Groups 数据共享与深度链接直达），完美适配 iPhone 与 iPhone Duo 双屏折叠展开态。

---

## 架构与技术栈

| 层次 / 模块 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| **架构模式** | Clean Architecture + MVVM-C | 严格分层：Application / Core / Domain / Data / DesignSystem / Features |
| **响应式驱动** | RxSwift、RxCocoa、RxRelay | 统一 Input / Output 规范，单向数据流解耦 |
| **本地持久化** | WCDB.swift、SQLite | 响应式数据仓储层，批量读取与聚合优化 |
| **界面与布局** | UIKit、SnapKit、IGListKit | Auto Layout 弹性布局，朋友圈流式排版 |
| **网络与图片** | Moya、Alamofire、Kingfisher | 声明式 API 请求，图片多级缓存与内存降采样 |
| **媒体预览** | JXPhotoBrowser、ZLPhotoBrowser | 图片浏览器与相册选择，接入 ActionSheet 长按保存 |
| **交互弹窗** | BottomPopup、ActionSheet | 自定义轻量级弹性滑动手势底部容器 |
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
│   │   ├── Application/              # AppDelegate / SceneDelegate 生命周期
│   │   ├── Core/                     # 架构基类、DI 容器、OSLog、通用工具
│   │   ├── Domain/                   # 纯 Swift 业务实体与仓储协议 (Clean Domain)
│   │   ├── Data/                     # WCDB 仓储实现与数据映射 (Data Repositories)
│   │   ├── DesignSystem/             # 设计系统、主题色彩、BottomPopup、ActionSheet
│   │   ├── Features/                 # 业务功能模块 (Chat, Conversation, Contacts, Moments, Settings)
│   │   └── Resources/                # 多语言、媒体素材与资产目录
│   ├── Assets.xcassets/              # App 图标与静态图片资源
│   ├── Info.plist                    # 配置文件
│   └── JetChat.entitlements          # 主 App 签名凭据 (App Groups)
├── JetChatWidget/                    # iOS 桌面小组件扩展 (WidgetKit)
│   └── JetChatWidgetExtension.entitlements
├── JetChatTests/                     # 单元测试 (覆盖 ViewModel、DB 仓储、多语言与实体)
├── JetChatUITests/                   # UI 自动化端到端测试
└── Podfile                           # CocoaPods 依赖定义
```

---

## 自动化测试

```bash
# 运行单元测试（34 项全量用例）
xcodebuild test \
  -workspace JetChat/JetChat.xcworkspace \
  -scheme JetChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:JetChatTests

# 运行 UI 自动化端到端测试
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
