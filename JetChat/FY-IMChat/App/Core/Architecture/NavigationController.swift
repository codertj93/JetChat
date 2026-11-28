//
//  NavigationController.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 纯 Swift 现代全屏侧滑手势导航控制器。
/// 无缝替换第三方 OC 库，安全处理一级根视图手势禁用与转场冲突。
open class NavigationController: UINavigationController, UIGestureRecognizerDelegate {

    open override func viewDidLoad() {
        super.viewDidLoad()
        setupGesture()
        setupAppearance()
    }

    private func setupGesture() {
        guard let interactivePopGestureRecognizer = interactivePopGestureRecognizer else { return }
        guard let gestureTargets = interactivePopGestureRecognizer.value(forKey: "targets") as? [NSObject],
              let firstTarget = gestureTargets.first,
              let target = firstTarget.value(forKey: "target") else { return }

        let handleNavigationTransition = Selector(("handleNavigationTransition:"))
        let fullScreenPan = UIPanGestureRecognizer(target: target, action: handleNavigationTransition)
        fullScreenPan.delegate = self
        view.addGestureRecognizer(fullScreenPan)
        interactivePopGestureRecognizer.isEnabled = false
    }

    private func setupAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundEffect = UIBlurEffect(style: .systemMaterial)
        appearance.shadowColor = .clear
        navigationBar.standardAppearance = appearance
        navigationBar.scrollEdgeAppearance = appearance
        navigationBar.compactAppearance = appearance
    }

    open override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        if viewControllers.count > 0 {
            viewController.hidesBottomBarWhenPushed = true
        }
        super.pushViewController(viewController, animated: animated)
    }

    // MARK: - <UIGestureRecognizerDelegate>

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // 仅在非根控制器且没有正在转场时允许侧滑返回
        guard viewControllers.count > 1 else { return false }
        if let isTransitioning = value(forKey: "_isTransitioning") as? Bool, isTransitioning {
            return false
        }
        return true
    }
}
