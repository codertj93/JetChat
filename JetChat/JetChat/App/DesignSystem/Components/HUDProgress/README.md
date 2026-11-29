# JTHUD & JTProgressHUD (iOS 纯 Swift 原生企业级提示框库)

JTHUD 是专为现代 iOS 打造的 100% 纯 Swift、企业级高扩展 HUD / Toast 核心引擎，完全对标并超越 `MBProgressHUD`。具备 **零第三方外部依赖（纯原生 UIKit）**、**零业务侵入性**，可直接将当前 `HUDProgress` 目录拖入任意 iOS 项目即可无缝使用。

---

## 一、 核心架构设计与目录结构

```
HUDProgress/
├── HUDAssets/                  # HUD 状态图片素材目录（直接为普通文件夹，随时预览与拖拽替换）
│   ├── icon_hud_success@2x.png / @3x.png  # 成功对勾图标
│   ├── icon_hud_failure@2x.png / @3x.png  # 失败叉号图标
│   ├── icon_hud_error@2x.png   / @3x.png  # 异常/错误图标
│   └── icon_status_error@2x.png/ @3x.png  # 警告提示图标
├── JTHUD.swift                 # 核心视图容器与动画调度引擎
├── JTProgressHUD.swift          # 便捷门面调用类（单行代码弹框，提供 AppHUD 全局别名）
├── JTHUD+Convenience.swift     # 活跃窗口自动解析、Swift Concurrency (async/await) 支持及 UIView 扩展
├── JTHUDBezelView.swift        # 居中毛玻璃/纯色信息卡片（支持安全区边界防溢出）
├── JTHUDIndicators.swift       # 指示器组（菊花、环形/饼图/水平进度、矢量 CAShapeLayer 描边 fallback）
├── JTHUDMode.swift             # 运行模式、动画模式、交互手势拦截与位置枚举
└── JTHUDDelegate.swift         # 生命周期回调协议
```

---

## 二、 现代 iOS 特性与告警规避

1. **废弃 API 绝缘**：
   - 彻底移除了已在 iOS 15 废弃的 `contentEdgeInsets`，全面拥抱 `UIButton.Configuration.plain()` 与 `NSDirectionalEdgeInsets`。
   - 彻底移除了已在 iOS 15 废弃的 `UIApplication.shared.windows`，采用基于 `UIWindowScene` 的活跃窗口解析链（优先活跃 Scene -> 优雅回退 `delegate?.window`）。
   - 针对 iOS 17 废弃的 `traitCollectionDidChange`，采用 `registerForTraitChanges` 监听深浅色外观变化。
2. **零内存泄漏（Zero Retain Cycles）**：
   - 隐藏延时（Delay Timer）、最小展示时间（MinShow Timer）与宽限时间（Grace Timer）全量使用基于 `Timer(..., repeats: false) { [weak self] _ in }` 的弱引用闭包，杜绝经典 Timer 强引用闭环。

---

## 三、 多端与界面全向适配特性

1. **横竖屏自由旋转（Orientation Adaptation）**：
   - 监听 `UIDevice.orientationDidChangeNotification`，在屏幕发生旋转时自适应更新容器边界与 safeArea 相对偏移。
   - 自动在 `layoutSubviews()` 校验并同步父容器最新 Bounds。
2. **多设备与安全区无缝兼容（Device Compatibility）**：
   - **灵动岛（Dynamic Island）与刘海屏（Notch）**：靠顶（`.top(offset:)`）与靠底（`.bottom(offset:)`）Toast 均严格锚定于 `safeAreaLayoutGuide`，绝不遮挡灵动岛或底部 Home Indicator。
   - **经典小屏（iPhone SE）**：四周设置 `margin: CGFloat = 20.0` 防溢出高优先级约束（Priority 999），多行超长文字自动依据 `preferredMaxLayoutWidth` 精准折行，绝不超出视口。
   - **iPad 多任务与分屏（Split View / Slide Over / Stage Manager）**：卡片尺寸根据宿主视图动态计算 `maxAllowedWidth / Height`，无论全屏还是 1/3 分屏均呈现黄金视觉比例。
   - **双屏/折叠设备（如 iPhone Duo）**：支持展开与折叠态下的动态几何重排。
3. **软键盘智能规避（Keyboard Avoidance）**：
   - 内置 `avoidsKeyboard = true`，当键盘升起时，底部与居中 HUD 会平滑上浮规避遮挡，键盘收起时自动回弹。

---

## 四、 灵活的图片资源配置（无需 Bundle）

所有 HUD 状态图标已存放于普通文件夹 `HUDAssets/` 下，不仅在 Xcode 目录树中一目了然、支持直接预览与替换，还支持代码全局动态配置：

```swift
// 1. 全局一行代码自定义覆盖默认图标（可选）：
JTHUDAssetImage.customSuccessImage = UIImage(named: "my_custom_success")
JTHUDAssetImage.customErrorImage   = UIImage(named: "my_custom_error")

// 2. 外部无任何图片资源时的优雅 Fallback：
// 若项目未引入任何图片文件，JTHUD 内部内置了纯代码编写的 CAShapeLayer 矢量动效（平滑描边打勾、错误叉号），无需任何图片依然能优雅展示！
```

---

## 五、 常用 API 示例

### 1. 经典门面调用 (JTProgressHUD / AppHUD)
```swift
// 菊花加载
JTProgressHUD.show()
JTProgressHUD.showStatus("正在处理中...")

// 成功、失败、错误、纯文本 Toast (默认 1.5s 自动消失)
JTProgressHUD.showSuccess("保存成功")
JTProgressHUD.showFailure("网络连接超时")
JTProgressHUD.showImageError("权限不足")
JTProgressHUD.showMessage("已复制到剪贴板")

// 隐藏
JTProgressHUD.hide()
```

### 2. UIView 一行代码扩展
```swift
// 在当前视图展示
view.showHUD(status: "上传中...")
view.showToast(message: "操作成功", position: .bottom(offset: 20))
view.hideHUD()
```

### 3. Swift Concurrency (async/await)
```swift
let result = try await JTHUD.runAsync(status: "正在拉取最新数据...") {
    try await networkService.fetchUserProfile()
}
```
