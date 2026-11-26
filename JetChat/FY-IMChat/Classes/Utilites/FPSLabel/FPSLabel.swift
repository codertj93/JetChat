//
//  FPSLabel.swift
//  FPSDemo
//
//  Created by just so so on 2019/10/7.
//  Copyright © 2019 bruce yao. All rights reserved.
//

import UIKit

/// 纯 Swift 弱引用 DisplayLink 代理，彻底替代 Objective-C `WeakProxy.h/.m`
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

/// 帧率实时监测标签（DEBUG 模式下挂载于主窗口）
class FPSLabel: UILabel {
    private var link: CADisplayLink?
    private var count: UInt = 0
    private var lastTime: TimeInterval = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 5
        layer.masksToBounds = true
        backgroundColor = UIColor(white: 0, alpha: 0.7)
        font = UIFont(name: "Menlo", size: 14)
        self.textAlignment = .center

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
        let color = UIColor(hue: CGFloat(0.27 * (progress - 0.2)), saturation: 1, brightness: 0.9, alpha: 1)
        self.textColor = color
        self.text = String(format: "%.0lf FPS", round(fps))
    }
}
