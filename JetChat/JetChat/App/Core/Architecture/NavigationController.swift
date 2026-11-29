//
//  NavigationController.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import SwiftTheme
import RxSwift
import RxCocoa

/// 统一全局导航控制器，支持 SwiftTheme 换肤、高对比度返回按钮以及全屏右滑返回手势。
open class NavigationController: UINavigationController {

    open override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    private var titleTextAttributes: [NSAttributedString.Key: NSObject] {
        return [
            .font: UIFont.PingFangMedium(17),
            .foregroundColor: UIColor.white
        ]
    }

    private func createBackButton() -> UIButton {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 0, y: 0, width: 40, height: 44)
        button.contentHorizontalAlignment = .center
        button.theme.buttonImage(from: themed { $0.nav_back_image }, for: .normal)
        button.addTarget(self, action: #selector(pop), for: .touchUpInside)
        return button
    }

    open override func viewDidLoad() {
        super.viewDidLoad()
        didInitialize()
    }

    func didInitialize() {
        navigationBar.shadowImage = UIImage()
        settingNavBarStyle()
        delegate = self
        navigationBar.isTranslucent = false
        interactivePopGestureRecognizer?.delegate = self
    }

    @objc private func settingNavBarStyle() {
        let lightAppearance = UINavigationBarAppearance()
        lightAppearance.configureWithDefaultBackground()
        lightAppearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialLight)
        lightAppearance.shadowImage = UIImage()
        lightAppearance.shadowColor = nil
        lightAppearance.titleTextAttributes = titleTextAttributes
        lightAppearance.backgroundColor = ThemeType.lightTheme.navBackgroundColor.withAlphaComponent(0.86)

        let darkAppearance = UINavigationBarAppearance()
        darkAppearance.configureWithDefaultBackground()
        darkAppearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialDark)
        darkAppearance.shadowImage = UIImage()
        darkAppearance.shadowColor = nil
        darkAppearance.titleTextAttributes = titleTextAttributes
        darkAppearance.backgroundColor = ThemeType.darkTheme.navBackgroundColor.withAlphaComponent(0.86)

        let appearancePicker = ThemeNavigationBarAppearancePicker(appearances: lightAppearance, darkAppearance)
        navigationBar.theme_standardAppearance = appearancePicker
        navigationBar.theme_scrollEdgeAppearance = appearancePicker
        navigationBar.theme_compactAppearance = appearancePicker

        navigationBar.theme.barTintColor = themed { $0.navBackgroundColor }
        navigationBar.titleTextAttributes = titleTextAttributes
        navigationBar.tintColor = .Color_White_FFFFFF
    }
}

// MARK: - UINavigationControllerDelegate & UIGestureRecognizerDelegate

extension NavigationController: UINavigationControllerDelegate, UIGestureRecognizerDelegate {

    private static var isTransitioningKey: UInt8 = 0
    private var isTransitioning: Bool {
        get { (objc_getAssociatedObject(self, &Self.isTransitioningKey) as? Bool) ?? false }
        set { objc_setAssociatedObject(self, &Self.isTransitioningKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    open override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        if viewControllers.count > 0 {
            viewController.hidesBottomBarWhenPushed = true
            let backItem = UIBarButtonItem(customView: createBackButton())
            viewController.navigationItem.leftBarButtonItem = backItem
            interactivePopGestureRecognizer?.isEnabled = true
        }
        isTransitioning = true
        super.pushViewController(viewController, animated: animated)
    }

    public func navigationController(_ navigationController: UINavigationController, didShow viewController: UIViewController, animated: Bool) {
        isTransitioning = false
        if viewController is ChatViewController {
            interactivePopGestureRecognizer?.isEnabled = false
            fd_fullscreenPopGestureRecognizer.isEnabled = false
        }
    }

    @objc private func pop() {
        popViewController(animated: true)
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard viewControllers.count > 1 else { return false }
        if isTransitioning {
            return false
        }
        return true
    }
}
