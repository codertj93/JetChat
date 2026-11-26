//
//  FYBaseNavigationController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import SwiftTheme
import RxSwift
import RxCocoa

class FYBaseNavigationController: UINavigationController {

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    private var titleTextAttributes: [NSAttributedString.Key : NSObject] {
        return [NSAttributedString.Key.font:UIFont.PingFangMedium(17),
                NSAttributedString.Key.foregroundColor:UIColor.white]
    }

    private lazy var backButton: UIButton = {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 0, y: 0, width: 40, height: 40)
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = .zero
        button.configuration = configuration
        button.contentHorizontalAlignment = .leading
        button.theme.buttonImage(from: themed { $0.nav_back_image }, for: .normal)
        button.addTarget(self, action: #selector(pop), for: .touchUpInside)
        return button
    }()

    // MARK: - Life cycle

    override func viewDidLoad() {
        super.viewDidLoad()

        didInitialize()
    }

    // 初始化导航栏
    func didInitialize() {
        self.navigationBar.shadowImage = UIImage()

        settingNavBarStyle()

        // 设置代理
        delegate = self
        self.navigationBar.isTranslucent = false
        self.interactivePopGestureRecognizer?.delegate = self
    }

    private func addThemeChangedNoti() {
        NotificationCenter.default.addObserver(self, selector: #selector(settingNavBarStyle), name: .kTraitCollectionDidChange, object: nil)
    }

    // MARK: - Notification

    @objc private func settingNavBarStyle() {
        let lightAppearance = UINavigationBarAppearance()
        lightAppearance.configureWithDefaultBackground()
        lightAppearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialLight)
        lightAppearance.shadowImage = UIImage()
        lightAppearance.shadowColor = nil
        lightAppearance.titleTextAttributes = self.titleTextAttributes
        lightAppearance.backgroundColor = ThemeType.lightTheme.FYColor_Nav_BackgroundColor.withAlphaComponent(0.86)

        let darkAppearance = UINavigationBarAppearance()
        darkAppearance.configureWithDefaultBackground()
        darkAppearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialDark)
        darkAppearance.shadowImage = UIImage()
        darkAppearance.shadowColor = nil
        darkAppearance.titleTextAttributes = self.titleTextAttributes
        darkAppearance.backgroundColor = ThemeType.darkTheme.FYColor_Nav_BackgroundColor.withAlphaComponent(0.86)

        let appearancePicker = ThemeNavigationBarAppearancePicker(appearances: lightAppearance, darkAppearance)
        self.navigationBar.theme_standardAppearance = appearancePicker
        self.navigationBar.theme_scrollEdgeAppearance = appearancePicker
        self.navigationBar.theme_compactAppearance = appearancePicker

        self.navigationBar.theme.barTintColor = themed { $0.FYColor_Nav_BackgroundColor }
        self.navigationBar.titleTextAttributes = self.titleTextAttributes
        self.navigationBar.tintColor = .Color_White_FFFFFF
    }
}


// MARK: - UINavigationControllerDelegate

extension FYBaseNavigationController: UINavigationControllerDelegate, UIGestureRecognizerDelegate {

    override func pushViewController(_ viewController: UIViewController, animated: Bool) {

        if self.viewControllers.count > 0 {
            // 隐藏tabBar
            viewController.hidesBottomBarWhenPushed = true

            let backItem = UIBarButtonItem(customView: self.backButton)
            viewController.navigationItem.leftBarButtonItem = backItem
            // 手势可用
            self.interactivePopGestureRecognizer?.isEnabled = true
        }

        super.pushViewController(viewController, animated: animated)
    }

    /// 返回&出栈
    @objc private func pop() {
        self.popViewController(animated: true)
    }
}
