//
//  JTHUD+Convenience.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

// MARK: - 全局便捷语义方法与 Swift Concurrency 支持

extension JTHUD {

    /// 查找当前活跃的 Key Window 作为 HUD 默认承载容器（零项目侵入，纯原生标准 UIKit，适用于任何工程）
    public static func activeWindow() -> UIWindow {
        if #available(iOS 13.0, *) {
            let windowScenes = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .filter { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive }
            for scene in windowScenes {
                if let keyWindow = scene.windows.first(where: { $0.isKeyWindow && $0.windowLevel == .normal && !$0.isHidden }) {
                    return keyWindow
                }
                if let normalWindow = scene.windows.first(where: { $0.windowLevel == .normal && !$0.isHidden }) {
                    return normalWindow
                }
            }
        }
        if let delegateWindow = UIApplication.shared.delegate?.window, let win = delegateWindow {
            return win
        }
        return UIWindow()
    }

    private static func resolveTargetView(_ view: UIView?) -> UIView {
        return view ?? activeWindow()
    }

    // MARK: - 语义化快速调用

    /// 显示普通菊花加载中 (需手动调用 hide 隐藏)
    @discardableResult
    public static func showLoading(status: String? = nil, to view: UIView? = nil) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .indeterminate
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        return hud
    }

    /// 显示成功提示 (优先加载 icon_hud_success，默认 1.5s 后自动消失)
    @discardableResult
    public static func showSuccess(status: String? = nil, image: UIImage? = nil, to view: UIView? = nil, delay: TimeInterval = 1.5) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .success(image)
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        hud.hide(animated: true, afterDelay: delay)
        return hud
    }

    /// 显示失败提示 (优先加载 icon_hud_failure，默认 1.5s 后自动消失)
    @discardableResult
    public static func showFailure(status: String? = nil, image: UIImage? = nil, to view: UIView? = nil, delay: TimeInterval = 1.5) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .failure(image)
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        hud.hide(animated: true, afterDelay: delay)
        return hud
    }

    /// 显示异常/错误提示 (优先加载 icon_hud_error，默认 1.5s 后自动消失)
    @discardableResult
    public static func showError(status: String? = nil, image: UIImage? = nil, to view: UIView? = nil, delay: TimeInterval = 1.5) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .error(image)
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        hud.hide(animated: true, afterDelay: delay)
        return hud
    }

    /// 显示警告/提醒提示 (优先加载 icon_status_error，默认 1.5s 后自动消失)
    @discardableResult
    public static func showWarning(status: String? = nil, image: UIImage? = nil, to view: UIView? = nil, delay: TimeInterval = 1.5) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .warning(image)
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        hud.hide(animated: true, afterDelay: delay)
        return hud
    }

    /// 显示纯文本 Toast 提示 (自动隐藏，支持穿透与多位置适配)
    @discardableResult
    public static func showToast(_ message: String,
                                 to view: UIView? = nil,
                                 position: JTHUDPosition = .center,
                                 passThrough: Bool = true,
                                 delay: TimeInterval = 1.5) -> JTHUD {
        let container = resolveTargetView(view)
        hide(for: container, animated: false)

        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .text
        hud.label.text = message
        hud.label.isHidden = false
        hud.label.numberOfLines = 0
        hud.interactionMode = passThrough ? .passThroughTouches : .blockTouches
        hud.position = position

        hud.hide(animated: true, afterDelay: delay)
        return hud
    }

    /// 显示环形确定进度框 (0.0 ~ 1.0)
    @discardableResult
    public static func showProgress(_ progress: Float, status: String? = nil, to view: UIView? = nil) -> JTHUD {
        let container = resolveTargetView(view)
        if let existing = hud(for: container), existing.mode == .annularDeterminate {
            existing.progress = progress
            if let status = status {
                existing.label.text = status
                existing.label.isHidden = status.isEmpty
            }
            return existing
        }

        hide(for: container, animated: false)
        let hud = JTHUD.show(addedTo: container, animated: true)
        hud.mode = .annularDeterminate
        hud.progress = progress
        if let status = status, !status.isEmpty {
            hud.label.text = status
            hud.label.isHidden = false
        }
        return hud
    }

    /// 全局隐藏指定视图或主窗口上的 HUD
    @discardableResult
    public static func dismiss(from view: UIView? = nil, animated: Bool = true) -> Bool {
        let container = resolveTargetView(view)
        return hide(for: container, animated: animated)
    }

    // MARK: - Swift Concurrency (async/await) 支持

    /// 包装异步任务并在任务执行期间显示 HUD，完成后自动销毁并返回任务结果
    @discardableResult
    @MainActor
    public static func runAsync<T>(status: String = "加载中...",
                                  to view: UIView? = nil,
                                  operation: () async throws -> T) async rethrows -> T {
        let hud = showLoading(status: status, to: view)
        defer {
            hud.hide(animated: true)
        }
        return try await operation()
    }
}

// MARK: - UIView 便捷扩展 (实现任意视图一行代码调用，极致好用)

extension UIView {

    /// 在当前视图展示 Loading 菊花
    @discardableResult
    public func showHUD(status: String? = nil) -> JTHUD {
        return JTHUD.showLoading(status: status, to: self)
    }

    /// 在当前视图展示成功提示
    @discardableResult
    public func showSuccess(text: String, delay: TimeInterval = 1.5) -> JTHUD {
        return JTHUD.showSuccess(status: text, to: self, delay: delay)
    }

    /// 在当前视图展示失败提示
    @discardableResult
    public func showFailure(text: String, delay: TimeInterval = 1.5) -> JTHUD {
        return JTHUD.showFailure(status: text, to: self, delay: delay)
    }

    /// 在当前视图展示错误提示
    @discardableResult
    public func showError(text: String, delay: TimeInterval = 1.5) -> JTHUD {
        return JTHUD.showError(status: text, to: self, delay: delay)
    }

    /// 在当前视图展示 Toast
    @discardableResult
    public func showToast(message: String, position: JTHUDPosition = .center, delay: TimeInterval = 1.5) -> JTHUD {
        return JTHUD.showToast(message, to: self, position: position, delay: delay)
    }

    /// 隐藏当前视图上的 HUD
    @discardableResult
    public func hideHUD(animated: Bool = true) -> Bool {
        return JTHUD.hide(for: self, animated: animated)
    }
}
