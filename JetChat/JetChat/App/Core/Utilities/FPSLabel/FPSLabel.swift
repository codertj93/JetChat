//
//  FPSLabel.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/10/7.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 纯 Swift 弱引用 DisplayLink 代理，彻底替代 Objective-C `WeakProxy`
private final class WeakDisplayLinkProxy: NSObject {
    weak var target: FPSLabel?

    init(_ target: FPSLabel) {
        self.target = target
        super.init()
    }

    @objc func tick(_ link: CADisplayLink) {
        target?.tick(link)
    }
}

/// 帧率实时监测标签（DEBUG 模式下常驻悬浮可拖拽控件，支持自动吸附屏幕左右边缘）
class FPSLabel: UILabel {
    private var link: CADisplayLink?
    private var count: UInt = 0
    private var lastTime: TimeInterval = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupStyleAndGesture()

        // 使用纯 Swift 弱引用代理防止 CADisplayLink 循环引用
        link = CADisplayLink(target: WeakDisplayLinkProxy(self), selector: #selector(WeakDisplayLinkProxy.tick(_:)))
        link?.add(to: RunLoop.main, forMode: .common)
    }

    deinit {
        link?.invalidate()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupStyleAndGesture() {
        layer.cornerRadius = 6
        layer.masksToBounds = true
        backgroundColor = UIColor.black.withAlphaComponent(0.72)
        font = UIFont(name: "Menlo-Bold", size: 12) ?? UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .bold)
        textAlignment = .center
        isUserInteractionEnabled = true

        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        addGestureRecognizer(panGesture)
    }

    // MARK: - Drag & Auto-Snap

    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        guard let window = self.superview else { return }
        let translation = gesture.translation(in: window)

        switch gesture.state {
        case .changed:
            center = CGPoint(x: center.x + translation.x, y: center.y + translation.y)
            gesture.setTranslation(.zero, in: window)
        case .ended, .cancelled:
            snapToScreenEdge(in: window)
        default:
            break
        }
    }

    /// 拖拽结束时根据当前位置自动弹性吸附至屏幕左侧或右侧
    private func snapToScreenEdge(in window: UIView) {
        let safeArea = window.safeAreaInsets
        let margin: CGFloat = 10.0
        let windowBounds = window.bounds

        let minX = safeArea.left + margin
        let maxX = windowBounds.width - safeArea.right - bounds.width - margin
        let minY = safeArea.top + margin
        let maxY = windowBounds.height - safeArea.bottom - bounds.height - margin

        // 判断靠近左侧还是右侧
        let targetX = (center.x < windowBounds.width * 0.5) ? minX : maxX
        // 限制 Y 轴范围在安全区域内
        let targetY = max(minY, min(frame.origin.y, maxY))

        UIView.animate(
            withDuration: 0.35,
            delay: 0,
            usingSpringWithDamping: 0.75,
            initialSpringVelocity: 0.6,
            options: [.curveEaseOut, .allowUserInteraction],
            animations: {
                self.frame.origin = CGPoint(x: targetX, y: targetY)
            },
            completion: nil
        )
    }

    // MARK: - CADisplayLink Tick

    @objc fileprivate func tick(_ link: CADisplayLink) {
        if lastTime == 0 {
            lastTime = link.timestamp
            return
        }
        count += 1
        let delta = link.timestamp - lastTime
        if delta < 1 {
            return
        }
        lastTime = link.timestamp
        let fps = Double(count) / delta
        count = 0
        let progress = fps / 60.0
        let color = UIColor(hue: CGFloat(0.27 * (progress - 0.2)), saturation: 1, brightness: 0.95, alpha: 1)
        self.textColor = color
        self.text = String(format: "%.0lf FPS", round(fps))
    }
}
