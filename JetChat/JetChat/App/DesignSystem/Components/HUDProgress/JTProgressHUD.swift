//
//  JTProgressHUD.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019-2026 Jett. All rights reserved.
//

import UIKit

/// 弹框自动消失默认延时 (秒)
public let kHUDDefaultDismissDelay: TimeInterval = 1.5

/// 现代纯 Swift 统一 HUD 提示框配置与展示管理类 (全面基于原生自研 JTHUD 引擎)
public class JTProgressHUD: NSObject {

    public static let defaultDismissDelay: TimeInterval = kHUDDefaultDismissDelay
    fileprivate static let kRegularFont = JTHUDBezelView.defaultFont(size: 14, weight: .regular)

    /// 获取用于显示提示框的活跃主窗口（基于 iOS 17.6+ UIWindowScene）
    public class func hudWindow() -> UIWindow {
        return JTHUD.activeWindow()
    }

    /// 主线程安全调度辅助函数：主线程直接同步执行，子线程异步派发
    private static func performOnMainThread(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    /// 统一核心呈现器：消除重复样板代码，集中管理样式、内边距、动画与自动隐藏
    @discardableResult
    private static func present(mode: JTHUDMode,
                                message: String? = nil,
                                numberOfLines: Int = 1,
                                to targetView: UIView? = nil,
                                animated: Bool = true,
                                delay: TimeInterval? = nil,
                                passThrough: Bool = true) -> JTHUD {
        let container = targetView ?? hudWindow()
        JTHUD.hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: animated)
        hud.mode = mode

        if let msg = message, !msg.isEmpty {
            hud.label.text = msg
            hud.label.isHidden = false
            hud.label.numberOfLines = numberOfLines
        } else {
            hud.label.isHidden = true
        }

        hud.label.textColor = .white
        hud.label.font = kRegularFont
        hud.contentColor = .white
        hud.bezelView.style = .solidColor(JTHUDBezelView.defaultBezelColor)
        hud.animationType = .zoom
        hud.interactionMode = passThrough ? .passThroughTouches : .blockTouches
        hud.removeFromSuperViewOnHide = true

        if let delay = delay {
            hud.hide(animated: animated, afterDelay: delay)
        }

        return hud
    }

    // MARK: - 具体样式设置

    /// 普通的菊花HUD (需要手动隐藏)
    public class func show(to view: UIView? = nil) {
        performOnMainThread {
            present(mode: .indeterminate, to: view, passThrough: true)
        }
    }

    /// 带文字的菊花HUD (需手动隐藏)
    public class func showStatus(_ status: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .indeterminate, message: status, to: view, passThrough: true)
        }
    }

    /// 普通文本提示HUD (自动隐藏)
    public class func showMessage(_ message: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .text, message: message, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// 长类型文本提示HUD (自动隐藏，自适应多行折行)
    public class func showLongMessage(_ message: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .text, message: message, numberOfLines: 0, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// 成功提示HUD (正确优先使用 HUDAssets.bundle/icon_hud_success 图标)
    public class func showSuccess(_ success: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .success(JTHUDAssetImage.success), message: success, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// 失败提示HUD (正确优先使用 HUDAssets.bundle/icon_hud_failure 图标)
    public class func showFailure(_ failure: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .failure(JTHUDAssetImage.failure), message: failure, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// 错误/异常提示HUD (正确优先使用 HUDAssets.bundle/icon_hud_error 图标)
    public class func showImageError(_ error: String, view: UIView? = nil) {
        performOnMainThread {
            present(mode: .error(JTHUDAssetImage.error), message: error, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// HUD立即消失
    public class func hide(_ view: UIView? = nil) {
        performOnMainThread {
            let container = view ?? hudWindow()
            container.isUserInteractionEnabled = true
            JTHUD.hide(for: container, animated: true)
        }
    }

    /// HUD指定时间消失
    public class func hideWithDelay(_ view: UIView? = nil, delay: TimeInterval = kHUDDefaultDismissDelay) {
        DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + delay) {
            let container = view ?? hudWindow()
            container.isUserInteractionEnabled = true
            JTHUD.hide(for: container, animated: true)
        }
    }
}

// MARK: - 扩展方法 (兼容指定父视图)

extension JTProgressHUD {

    /// 指定父视图提示HUD
    public class func showMessageInView(_ message: String, view: UIView) {
        performOnMainThread {
            present(mode: .text, message: message, to: view, delay: kHUDDefaultDismissDelay, passThrough: true)
        }
    }

    /// 指定父视图成功提示HUD (模态拦截以防多次重复提交)
    public class func showSuccessInView(_ success: String, view: UIView) {
        performOnMainThread {
            present(mode: .success(JTHUDAssetImage.success), message: success, to: view, delay: kHUDDefaultDismissDelay, passThrough: false)
        }
    }
}

// MARK: - 便捷全局别名

/// 现代工程语义化别名
public typealias AppHUD = JTProgressHUD
