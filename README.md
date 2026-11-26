<div align=center><img src="ScreenShot/JetChatSmall.png" width="914" height="162" /></div>

# JetChat

JetChat 是一个使用 Swift 5 构建的即时聊天示例工程，包含单聊、群聊、表情键盘、图片与视频消息、本地消息缓存、朋友圈、主题切换和 Widget。

![Platform](https://img.shields.io/badge/platform-iOS-blue)
![Language](https://img.shields.io/badge/language-Swift%205-orange)
![Minimum](https://img.shields.io/badge/iOS-17.6%2B-black)
![IDE](https://img.shields.io/badge/Xcode-27-blue)

## 功能

- 单聊、群聊、会话列表与未读角标
- 文字、表情、图片和视频消息
- `ZLPhotoBrowser` 相册选择，支持图片缓存、视频导出和封面生成
- `JXPhotoBrowser` 图片预览与系统视频播放
- 朋友圈、点赞、评论和九宫格图片
- SQLite/WCDB 本地消息与会话缓存
- 白天、黑夜和跟随系统主题
- 中英文语言切换
- Widget 最近聊天小/中尺寸布局，支持未读状态、隐私保护与点击直达会话
- iPhone 与 iPhone Duo 折叠、半展开和展开态自适应

## 技术栈

| 模块 | 技术 |
| --- | --- |
| UI | UIKit、MVVM、SnapKit |
| 响应式状态 | RxSwift、RxCocoa |
| 网络 | Moya、Alamofire |
| 本地存储 | WCDB.swift |
| 列表布局 | IGListKit |
| 图片加载 | Kingfisher |
| 图片浏览 | JXPhotoBrowser |
| 相册选择 | ZLPhotoBrowser |
| 主题 | SwiftTheme |
| 依赖管理 | CocoaPods |

## 运行环境

- iOS 17.6+
- Xcode 27
- Swift 5
- CocoaPods

## 安装与运行

```bash
cd JetChat
pod install
open FY-IMChat.xcworkspace
```

请始终打开 `.xcworkspace`，不要直接打开 `.xcodeproj`。

`Pods/` 目录不纳入版本控制。拉取代码后执行 `pod install` 即可恢复依赖；`Podfile.lock` 已提交，用于锁定依赖版本。

## 工程结构

```text
JetChat/
├── FY-IMChat.xcworkspace        # Xcode Workspace
├── FY-IMChat/                   # App 源码与资源
│   ├── Classes/AppDelegate/     # App/Scene 生命周期
│   ├── Classes/Base/            # 基础控制器与导航框架
│   ├── Classes/MainModule/      # 会话、联系人、朋友圈、个人中心
│   ├── Classes/Utilites/        # 数据库、主题、键盘和通用工具
│   ├── Assets.xcassets/         # 图片与演示资源
│   └── Info.plist
├── LocalPods/                   # 本地 R.swift Pod 源码
├── JetChatWidget/               # Widget 小组件
├── FY-IMChatTests/              # 单元测试
├── FY-IMChatUITests/            # UI 测试
└── Podfile
```

## 构建与测试

```bash
xcodebuild \
  -workspace FY-IMChat.xcworkspace \
  -scheme FY-IMChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  build
```

```bash
xcodebuild \
  -workspace FY-IMChat.xcworkspace \
  -scheme FY-IMChat \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  test
```

当前工程已覆盖 iPhone 17 Pro 与 iPhone Duo（iOS 27.2）的启动、导航、朋友圈、折叠、半展开和展开态切换验证。

## 代码同步

```bash
git fetch origin
git switch master
git pull --ff-only origin master
```

仓库地址：

```text
https://github.com/codertj93/JetChat
```

## 工程约定

- 使用 `UIWindowSceneDelegate` 管理窗口生命周期。
- 第三方框架通过 CocoaPods 导入，不依赖 Objective-C 桥接头。
- 动态尺寸基于当前 `UIWindowScene`，避免直接依赖固定的 `UIScreen.main.bounds`。
- IGListKit 更新统一调度到主线程下一布局周期，避免折叠切换期间触发 CollectionView 更新断言。
- 构建缓存默认输出到 `~/Library/Developer/Xcode/DerivedData`。
- 不要提交 `Pods/`、`DerivedData/`、`xcuserdata/`、`.DS_Store` 或签名凭据。

演示图片资源说明见 [THIRD_PARTY_ASSETS.md](THIRD_PARTY_ASSETS.md)。

## 截图

| 聊天 | 朋友圈 |
| --- | --- |
| ![聊天](ScreenShot/JetChat.gif) | ![朋友圈](ScreenShot/Moments.png) |

| 夜间模式 | 白天模式 |
| --- | --- |
| ![夜间模式](ScreenShot/DarkTheme.png) | ![白天模式](ScreenShot/LightTheme.png) |

## Widget

Widget 使用 App Group 同步最近聊天，支持小号和中号尺寸。点击组件后通过 `jetchat://chat?chatId=<id>` 直接进入目标会话，聊天内容在锁屏隐私场景下自动隐藏。

<table>
  <tr>
    <th align="center">小号与中号组件</th>
    <th align="center">点击直达聊天</th>
  </tr>
  <tr>
    <td align="center">
      <img src="ScreenShot/WidgetHome.png" width="230" alt="iPhone Widget 小号与中号组件" />
    </td>
    <td align="center">
      <img src="ScreenShot/WidgetChat.png" width="230" alt="点击 Widget 后直达会话" />
    </td>
  </tr>
</table>

## iPhone Duo

<table>
  <tr>
    <th align="center">闭合态</th>
    <th align="center">展开态</th>
  </tr>
  <tr>
    <td align="center">
      <img src="ScreenShot/DuoClosed.jpg" width="230" alt="iPhone Duo 闭合态" />
    </td>
    <td align="center">
      <img src="ScreenShot/DuoExpanded.jpg" width="460" alt="iPhone Duo 展开态" />
    </td>
  </tr>
</table>

## License

本项目基于 [MIT License](LICENSE) 开源。
