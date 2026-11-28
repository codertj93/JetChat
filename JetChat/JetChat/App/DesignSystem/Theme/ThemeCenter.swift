//
//  ThemeCenter.swift
//  JetChat
//
//  Created by Jett on 2022/4/30.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SwiftTheme

/// 全局主题服务单例（基于 SwiftTheme 驱动）
let themeService = SwiftThemeService.shared

/// 主题模式枚举
/// - system: 跟随系统 UserInterfaceStyle 自动切换
/// - light: 强制白天模式 (SwiftTheme index = 0)
/// - dark: 强制黑夜模式 (SwiftTheme index = 1)
public enum AppThemeMode: Int {
    /// 跟随系统
    case system = 0
    /// 白天模式
    case light = 1
    /// 黑夜模式
    case dark = 2

    public var title: String {
        switch self {
        case .system: return AppStrings.settingsThemeSystem
        case .light: return AppStrings.settingsThemeLight
        case .dark: return AppStrings.settingsThemeDark
        }
    }
}

/// 主题协议：定义全工程语义化颜色与图片资源规范
public protocol Theme {

    // MARK: - 导航栏 & TabBar
    /// 导航栏背景色   黑-> 10171B 白-> 696969
    var navBackgroundColor: UIColor { get }
    /// TabBar背景色 黑-> 181D21 白-> FFFFFF
    var tabBackgroundColor: UIColor { get }

    // MARK: - 背景色
    /// 一级模块背景色     黑 -> 181D21 白 -> FFFFFF
    var backgroundColor1: UIColor { get }
    /// 二级模块背景色     黑 -> 252D33 白 -> F6F6F6
    var backgroundColor2: UIColor { get }
    /// 三级模块背景色     黑 -> FFFFFF 白 -> 000000
    var backgroundColor3: UIColor { get }
    /// 黑 -> FFFFFF 白 -> F6F6F6
    var backgroundColor4: UIColor { get }
    /// 黑 -> 252D33 白 -> FFFFFF
    var backgroundColor5: UIColor { get }
    /// 黑 -> 2B343B 白 -> 384955
    var backgroundColor6: UIColor { get }
    /// 黑 -> 10171B 白 -> C0C0C0
    var backgroundColor7: UIColor { get }
    /// 黑 -> 000000 白 -> F6F6F6
    var backgroundColor8: UIColor { get }
    /// 黑 -> 10171B 白 -> 2C363E
    var backgroundColor9: UIColor { get }
    /// 黑 -> 2C363E 白 -> F6F6F6
    var backgroundColor10: UIColor { get }
    /// 黑 -> 0F1317 白 -> F6F6F6
    var backgroundColor11: UIColor { get }
    /// 黑 -> 2C363E 白 -> FFFFFF
    var backgroundColor12: UIColor { get }
    /// 黑 -> 272D34 白 -> F7F7F7
    var backgroundColor13: UIColor { get }
    /// 黑 -> 272D34 白 -> F8F8F8
    var backgroundColor14: UIColor { get }
    /// 黑 -> 10171B 白 -> CCCCCC
    var backgroundColor15: UIColor { get }

    // MARK: - 边框与分割线颜色
    /// 黑 -> 1E2328 白 -> E5E5E5
    var borderColor1: UIColor { get }
    /// 黑 -> 5A636D 白 -> E5E5E5
    var borderColor2: UIColor { get }
    /// 黑 -> 12171B 白 -> F6F6F6
    var borderColor3: UIColor { get }
    /// 黑 -> 181D21 白 -> E5E5E5
    var borderColor4: UIColor { get }
    /// 黑 -> FFFFFF 白 -> E5E5E5
    var borderColor5: UIColor { get }
    /// 黑 -> 1E2328 白 -> F6F6F6
    var borderColor6: UIColor { get }
    /// 黑 -> 272E37 白 -> E5E5E5
    var borderColor7: UIColor { get }
    /// 黑 -> 12171B 白 -> E5E5E5
    var borderColor8: UIColor { get }
    /// 黑 -> 2C363E 白 -> E5E5E5
    var borderColor9: UIColor { get }

    // MARK: - 占位符文本颜色 (Placeholder)
    /// 黑 -> 919191 白 -> B4B4B4
    var placeholderColor1: UIColor { get }
    /// 黑 -> 6D777C 白 -> 999999
    var placeholderColor2: UIColor { get }
    /// 黑 -> 999999 白 -> 999999
    var placeholderColor3: UIColor { get }

    // MARK: - 主副文本颜色 (TextColor)
    /// 黑 -> FFFFFF 白 -> 000000
    var mainTextColor1: UIColor { get }
    /// 黑 -> 5A636D 白 -> 77808A
    var mainTextColor2: UIColor { get }
    /// 黑 -> FFFFFF 白 -> 77808A
    var mainTextColor3: UIColor { get }
    /// 黑 -> 919191 白 -> 1D1E34
    var mainTextColor4: UIColor { get }
    /// 黑 -> 000000 白 -> FFFFFF
    var mainTextColor5: UIColor { get }
    /// 黑 -> 000000 白 -> 000000
    var mainTextColor6: UIColor { get }
    /// 黑 -> 5A636D 白 -> B4B4B4
    var mainTextColor7: UIColor { get }
    /// 黑 -> FFBF27 白 -> 000000
    var mainTextColor8: UIColor { get }
    /// 黑 -> FFFFFF 白 -> 666666
    var mainTextColor9: UIColor { get }
    /// 黑 -> 9BA1A4 白 -> 666666
    var mainTextColor10: UIColor { get }
    /// 黑 -> FFFFFF 白 -> 1A1F24
    var mainTextColor11: UIColor { get }
    /// 黑 -> FFFFFF 白 -> 1890FF
    var mainTextColor12: UIColor { get }

    // MARK: - 主题图片
    var nav_back_image: UIImage { get }
}

/// SwiftTheme 主题类型索引定义
/// - light: index = 0
/// - dark: index = 1
enum ThemeType: Int {
    case light = 0
    case dark = 1

    static let lightTheme = LightTheme()
    static let darkTheme = DarkTheme()

    var associatedObject: Theme {
        switch self {
        case .light:
            return Self.lightTheme
        case .dark:
            return Self.darkTheme
        }
    }
}

/// 基于 SwiftTheme (ThemeManager) 构建的高性能主题属性包装器
public struct ThemeAttribute<T> {
    let mapper: (Theme) -> T

    public init(_ mapper: @escaping (Theme) -> T) {
        self.mapper = mapper
    }

    /// 当前激活主题对应的属性值
    public var value: T {
        let currentType = ThemeType(rawValue: ThemeManager.currentThemeIndex) ?? .light
        return mapper(currentType.associatedObject)
    }

    /// 白天主题值 (index 0)
    public var lightValue: T {
        return mapper(ThemeType.lightTheme)
    }

    /// 黑夜主题值 (index 1)
    public var darkValue: T {
        return mapper(ThemeType.darkTheme)
    }

    /// 转换为 SwiftTheme 原生 ThemeColorPicker
    public func toColorPicker() -> ThemeColorPicker where T == UIColor {
        return ThemeColorPicker(colors: lightValue, darkValue)
    }

    /// 转换为 SwiftTheme 原生 ThemeColorPicker (Optional UIColor)
    public func toColorPicker(fallback: UIColor = .clear) -> ThemeColorPicker where T == UIColor? {
        return ThemeColorPicker(colors: lightValue ?? fallback, darkValue ?? fallback)
    }

    /// 转换为 SwiftTheme 原生 ThemeCGColorPicker
    public func toCGColorPicker() -> ThemeCGColorPicker where T == CGColor {
        return ThemeCGColorPicker(colors: lightValue, darkValue)
    }

    /// 转换为 SwiftTheme 原生 ThemeImagePicker
    public func toImagePicker() -> ThemeImagePicker where T == UIImage {
        return ThemeImagePicker(images: lightValue, darkValue)
    }

    /// 转换为 SwiftTheme 原生 ThemeImagePicker (Optional UIImage)
    public func toImagePicker() -> ThemeImagePicker where T == UIImage? {
        return ThemeImagePicker(images: lightValue ?? UIImage(), darkValue ?? UIImage())
    }
}

/// 构建类型安全的 SwiftTheme 属性选择器
func themed<T>(_ mapper: @escaping ((Theme) -> T)) -> ThemeAttribute<T> {
    return ThemeAttribute(mapper)
}

/// SwiftTheme 服务封装：将 ThemeManager 与响应式状态流无缝桥接
final class SwiftThemeService {
    static let shared = SwiftThemeService()

    private let relay = BehaviorRelay<ThemeType>(value: .light)

    /// 当前激活的 SwiftTheme 主题类型
    var type: ThemeType {
        return ThemeType(rawValue: ThemeManager.currentThemeIndex) ?? relay.value
    }

    /// 主题变更响应式流
    var typeStream: Observable<ThemeType> {
        return relay.asObservable()
    }

    private init() {
        ThemeManager.animationDuration = 0.25
    }

    /// 切换 SwiftTheme 主题索引，并广播 ThemeUpdateNotification
    func `switch`(_ themeType: ThemeType) {
        ThemeManager.setTheme(index: themeType.rawValue)
        relay.accept(themeType)
    }
}

// MARK: - SwiftTheme 强类型 DSL Proxy (零 Rx 订阅开销，底层直接挂载 SwiftTheme Picker)

/// 响应式主题代理对象，封装对 SwiftTheme 绑定的便捷支持
public struct ThemeProxy<Base: NSObject> {
    public let base: Base
    public init(_ base: Base) {
        self.base = base
    }
}

/// 支持响应式主题绑定的协议定义
public protocol ThemeCompatible: NSObjectProtocol {}
extension NSObject: ThemeCompatible {}

public extension ThemeCompatible where Self: NSObject {
    var theme: ThemeProxy<Self> {
        get { ThemeProxy(self) }
        set {}
    }
}

public extension ThemeProxy where Base: UIView {
    var backgroundColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_backgroundColor = newValue.toColorPicker() }
    }

    var tintColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_tintColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: UILabel {
    var textColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_textColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: UITextField {
    var textColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_textColor = newValue.toColorPicker() }
    }

    var placeholderColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set {
            let lightAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: newValue.lightValue]
            let darkAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: newValue.darkValue]
            base.theme_placeholderAttributes = ThemeStringAttributesPicker.pickerWithAttributes([lightAttrs, darkAttrs])
        }
    }
}

public extension ThemeProxy where Base: UITextView {
    var textColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_textColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: UIButton {
    func titleColor(from newValue: ThemeAttribute<UIColor>, for state: UIControl.State) {
        base.theme_setTitleColor(newValue.toColorPicker(), forState: state)
    }

    func buttonImage(from newValue: ThemeAttribute<UIImage>, for state: UIControl.State) {
        base.theme_setImage(newValue.toImagePicker(), forState: state)
    }

    func buttonImage(from newValue: ThemeAttribute<UIImage?>, for state: UIControl.State) {
        base.theme_setImage(newValue.toImagePicker(), forState: state)
    }
}

public extension ThemeProxy where Base: UIImageView {
    var image: ThemeAttribute<UIImage?> {
        get { fatalError("set only") }
        set { base.theme_image = newValue.toImagePicker() }
    }
}

public extension ThemeProxy where Base: UIPageControl {
    var pageIndicatorTintColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_pageIndicatorTintColor = newValue.toColorPicker() }
    }

    var currentPageIndicatorTintColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_currentPageIndicatorTintColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: UINavigationBar {
    var barTintColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_barTintColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: UITabBar {
    var barTintColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_barTintColor = newValue.toColorPicker() }
    }
}

public extension ThemeProxy where Base: CALayer {
    var borderColor: ThemeAttribute<CGColor> {
        get { fatalError("set only") }
        set { base.theme_borderColor = newValue.toCGColorPicker() }
    }

    var backgroundColor: ThemeAttribute<CGColor> {
        get { fatalError("set only") }
        set { base.theme_backgroundColor = newValue.toCGColorPicker() }
    }
}

@available(iOS 13.0, *)
public extension ThemeProxy where Base: UIBarAppearance {
    var backgroundColor: ThemeAttribute<UIColor> {
        get { fatalError("set only") }
        set { base.theme_backgroundColor = newValue.toColorPicker() }
    }
}

// MARK: - Center Manager

/// 主题配置持久化与生命周期管理中心
class ThemeCenter: NSObject {

    /// 单例
    static let shared = ThemeCenter()

    override init() {
        super.init()
    }

    /// 保存当前所选主题模式并立即通过 SwiftTheme 生效（无需重置根控制器）
    /// - Parameter mode: 主题模式（跟随系统 / 白天 / 黑夜）
    func saveSelectionTheme(mode: AppThemeMode) {
        UserDefaults.standard.set(mode.rawValue, forKey: kThemeSettingUserDefaultKey)
        applyTheme(mode: mode)
    }

    /// 根据主题模式驱动 SwiftTheme.ThemeManager 与窗口 UserInterfaceStyle
    func applyTheme(mode: AppThemeMode) {
        switch mode {
        case .light:
            themeService.switch(.light)
            updateWindowUserInterfaceStyle(.light)
        case .dark:
            themeService.switch(.dark)
            updateWindowUserInterfaceStyle(.dark)
        case .system:
            updateWindowUserInterfaceStyle(.unspecified)
            let systemStyle: UIUserInterfaceStyle = {
                if #available(iOS 13.0, *) {
                    if let window = kActiveWindow, window.traitCollection.userInterfaceStyle != .unspecified {
                        return window.traitCollection.userInterfaceStyle
                    }
                    if UITraitCollection.current.userInterfaceStyle != .unspecified {
                        return UITraitCollection.current.userInterfaceStyle
                    }
                    return UIScreen.main.traitCollection.userInterfaceStyle
                }
                return .light
            }()
            themeService.switch(systemStyle == .dark ? .dark : .light)
        }
    }

    /// 同步更新主窗口的 overrideUserInterfaceStyle，使系统原生弹窗/键盘自动跟随 SwiftTheme
    private func updateWindowUserInterfaceStyle(_ style: UIUserInterfaceStyle) {
        DispatchQueue.main.async {
            kActiveWindow?.overrideUserInterfaceStyle = style
        }
    }

    /// 当前已选主题模式（默认遵循系统模式）
    var currentTheme: AppThemeMode {
        if let lastTheme = UserDefaults.standard.value(forKey: kThemeSettingUserDefaultKey) as? Int {
            return AppThemeMode(rawValue: lastTheme) ?? .system
        } else {
            return .system
        }
    }
}
