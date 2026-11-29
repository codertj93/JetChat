//
//  AppCommon.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import SnapKit
import OSLog
@_exported import SmartCodable
@_exported import SwifterSwift

public typealias SmartCodable = SmartCodableX

// MARK: - 动态屏幕与安全区度量引擎（全面适配 iPhone Duo 折叠/展开双屏与多窗口 Resizable Scene）

/// 缓存主线程最近一次读取的窗口视口尺寸与安全区内边距（供后台预排版线程无锁安全读取，彻底杜绝 Main Thread Checker 告警）
private var _cachedMainScreenBounds = CGRect(x: 0, y: 0, width: 393, height: 852)
private var _cachedSafeAreaInsets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)

/// 获取当前活跃的主窗口（基于 iOS 17.6+ UIWindowScene 与多窗口 iPhone Duo 架构）
public var kActiveWindow: UIWindow? {
    guard Thread.isMainThread else { return nil }
    let scenes = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
    if let activeScene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first {
        if let keyWin = activeScene.windows.first(where: { $0.isKeyWindow }) ?? activeScene.windows.first(where: { $0.windowLevel == .normal }) {
            return keyWin
        }
    }
    return AppDelegate.app.window
}

/// 当前活跃窗口或主屏幕的实时边界（随 iPhone Duo 折叠/展开及旋转实时变化）
public var kScreen: CGRect {
    guard Thread.isMainThread else {
        return _cachedMainScreenBounds
    }
    if let windowBounds = kActiveWindow?.bounds, windowBounds.width > 0, windowBounds.height > 0 {
        _cachedMainScreenBounds = windowBounds
        return windowBounds
    }
    let bounds = UIScreen.main.bounds
    _cachedMainScreenBounds = bounds
    return bounds
}

/// 当前视口实时宽度（iPhone Duo 外屏 466pt / 内屏展开 669pt 或 951pt）
public var kScreenW: CGFloat {
    return kScreen.size.width
}

/// 当前视口实时高度
public var kScreenH: CGFloat {
    return kScreen.size.height
}

/// 是否处于 iPhone Duo 展开态或宽屏模式（宽度 >= 600pt）
public var isIPhoneDuoUnfolded: Bool {
    return kScreenW >= 600.0
}

public let kMargin = kFitScale(at: 10)
public let kLineMargin = kFitScale(at: 1)

/// 是否带有底部 Home Indicator 安全区
public let isIphoneX = { () -> Bool in
    return kWindowSafeAreaInset().bottom > 0.0
}

/// 动态获取当前活跃窗口的 SafeAreaInsets
public let kWindowSafeAreaInset = { () -> UIEdgeInsets in
    guard Thread.isMainThread else {
        return _cachedSafeAreaInsets
    }
    var insets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)
    if let winInsets = kActiveWindow?.safeAreaInsets, (winInsets.top > 0 || winInsets.bottom > 0) {
        insets = winInsets
        _cachedSafeAreaInsets = insets
    }
    return insets
}

/// 顶部安全区高度（动态）
public var kSafeAreaTop: CGFloat {
    let top = kWindowSafeAreaInset().top
    return top == 0 ? 20 : top
}

/// 底部安全区高度（动态）
public var kSafeAreaBottom: CGFloat {
    return kWindowSafeAreaInset().bottom
}

/// 状态栏高度（动态）
public var kStatusH: CGFloat {
    return kSafeAreaTop
}

/// 导航栏总高度（动态适配刘海屏、灵动岛及 iPhone Duo 展开态）
public var kNavigaH: CGFloat {
    return 44 + kStatusH
}

/// TabBar 总高度（动态）
public var kTabBarH: CGFloat {
    return 49 + kSafeAreaBottom
}

// MARK: - 动画执行时间
let kDuration: TimeInterval = 3.0

// MARK: - 偏好设置存储 Key
/// 应用是否首次启动
public let kAppLaunchUserDefaultsKey = "kAppLaunchUserDefaultsKey"
/// 应用当前语言设置
public let kAppLanguageUserDefaultsKey = "kAppLanguageUserDefaultsKey"
/// 白天夜间模式
public let kThemeSettingUserDefaultKey = "kThemeSettingUserDefaultKey"

// MARK: - FileManager Path
public let cachesURL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
public let libraryURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]

// MARK: - 当前窗口
var kCurrentWindow: UIWindow? {
    return kActiveWindow
}

// MARK: - 结构化日志

private let jetChatLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
    category: "Application"
)

/// 输出错误级结构化日志，用于数据库、网络和不可恢复业务错误。
public func appLogError(_ message: @autoclosure () -> String) {
    let msg = message()
    jetChatLogger.error("\(msg, privacy: .public)")
}

/// 输出关键业务状态结构化日志。
public func appLogInfo(_ message: @autoclosure () -> String) {
    let msg = message()
    jetChatLogger.info("\(msg, privacy: .public)")
}

/// 输出调试级结构化日志。
public func appLogDebug(_ message: @autoclosure () -> String) {
    let msg = message()
    jetChatLogger.debug("\(msg, privacy: .public)")
}

/// 统一调试打印出口
public func printLog<T>(_ message: T, fileName: String = #file, methodName: String = #function, lineNumber: Int = #line) {
    appLogDebug("\(methodName)#\(lineNumber): \(String(describing: message))")
}

// MARK: - 系统信息相关
let infoDictionary = Bundle.main.infoDictionary ?? [:]
/// 程序名称
let appDisplayName = (infoDictionary["CFBundleDisplayName"] as? String) ?? "JetChat"
/// 主程序版本号
let majorVersion = (infoDictionary["CFBundleShortVersionString"] as? String) ?? "1.0"

/// 设备唯一标识码
public let kDeviceUUID = { () -> String in
    return UIDevice.current.identifierForVendor?.uuidString ?? ""
}

// MARK: - 屏幕适配（针对 iPhone Duo 展开态限制最大放大倍率，防止字体/间距在宽屏下失真）
func kFitScale(at ratio: CGFloat) -> CGFloat {
    let clampedWidth = min(kScreenW, 466.0)
    return (clampedWidth / 375.0) * ratio
}
