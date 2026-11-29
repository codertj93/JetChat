//
//  JTHUDMode.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

// MARK: - HUD 模式

/// JTHUD 运行模式
public enum JTHUDMode: Equatable {
    /// 旋转菊花 (UIActivityIndicatorView)
    case indeterminate
    /// 扇形饼图确定进度 (0.0 ~ 1.0)
    case determinate
    /// 环形圆圈确定进度 (0.0 ~ 1.0)
    case annularDeterminate
    /// 水平横向确定进度条 (0.0 ~ 1.0)
    case determinateHorizontalBar
    /// 纯文本 Toast 提示
    case text
    /// 成功状态：优先展示专属图片资源（如 icon_hud_success），支持 fallback 矢量打勾动效
    case success(UIImage? = nil)
    /// 失败状态：优先展示专属图片资源（如 icon_hud_failure），支持 fallback 矢量红叉动效
    case failure(UIImage? = nil)
    /// 异常/错误状态：优先展示专属图片资源（如 icon_hud_error），支持 fallback 矢量红叉动效
    case error(UIImage? = nil)
    /// 警告/提醒状态：优先展示专属图片资源（如 icon_status_error），支持 fallback 矢量感叹号动效
    case warning(UIImage? = nil)
    /// 完全自定义视图
    case customView(UIView)

    public static func == (lhs: JTHUDMode, rhs: JTHUDMode) -> Bool {
        switch (lhs, rhs) {
        case (.indeterminate, .indeterminate),
             (.determinate, .determinate),
             (.annularDeterminate, .annularDeterminate),
             (.determinateHorizontalBar, .determinateHorizontalBar),
             (.text, .text):
            return true
        case (.success(let lImg), .success(let rImg)),
             (.failure(let lImg), .failure(let rImg)),
             (.error(let lImg), .error(let rImg)),
             (.warning(let lImg), .warning(let rImg)):
            return lImg == rImg
        case (.customView(let lView), .customView(let rView)):
            return lView === rView
        default:
            return false
        }
    }
}

// MARK: - 动画模式

/// JTHUD 显隐动画类型
public enum JTHUDAnimation: Int {
    /// 透明度渐隐渐现 (0.25s)
    case fade
    /// 居中弹性缩放动效 (显时放大、隐时缩小或放大)
    case zoom
    /// 自小放大 (0.65x -> 1.0x -> 1.35x)
    case zoomIn
    /// 自大缩小 (1.35x -> 1.0x -> 0.65x)
    case zoomOut
    /// 原生阻尼轻微弹性动效
    case spring
}

// MARK: - 背景样式

/// JTHUD 背景卡片材质样式
public enum JTHUDBackgroundStyle {
    /// 现代毛玻璃材质 (UIVisualEffectView)，自适应深色/浅色模式
    case blur(UIBlurEffect.Style)
    /// 纯色背景 (默认可设半透明黑或主题色)
    case solidColor(UIColor)
}

// MARK: - 交互模式

/// 触控手势拦截与穿透模式
public enum JTHUDInteractionMode {
    /// 模态阻断：拦截全屏触控事件，防止用户重复操作下方 UI
    case blockTouches
    /// 非模态穿透：除 HUD 卡片本身外，全屏其余区域穿透响应下方点击 (适合 Toast 浮窗)
    case passThroughTouches
}

// MARK: - 位置枚举

/// HUD 页面纵向定位
public enum JTHUDPosition: Equatable {
    /// 居中显示
    case center
    /// 靠上显示（附带 SafeArea 偏移量）
    case top(offset: CGFloat)
    /// 靠下显示（附带 SafeArea 偏移量，适合底部 Toast）
    case bottom(offset: CGFloat)
    /// 自定义绝对/相对偏移 (CGPoint)
    case custom(CGPoint)
}
