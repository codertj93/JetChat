//
//  MainTabBarController.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SwiftTheme

/// 现代架构主 TabBar 控制器。
/// 完美支持 iOS 26+ 悬浮毛玻璃 TabBar 样式，并具备未读角标自动响应式刷新。
public final class MainTabBarController: UITabBarController {

    private let container: AppContainerType
    private let disposeBag = DisposeBag()

    public init(container: AppContainerType = AppContainer.shared) {
        self.container = container
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupAppearance()
        setupViewControllers()
        bindUnreadBadge()
    }

    private func setupAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
        appearance.shadowColor = .clear

        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.titleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 10, weight: .medium),
            .foregroundColor: UIColor.colorWithHexStr("999999")
        ]
        itemAppearance.selected.titleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: UIColor.appThemeHexColor()
        ]

        appearance.stackedLayoutAppearance = itemAppearance
        appearance.inlineLayoutAppearance = itemAppearance
        appearance.compactInlineLayoutAppearance = itemAppearance

        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
        tabBar.isTranslucent = true

        // 统一主题背景绑定
        tabBar.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V1 }
    }

    private func setupViewControllers() {
        // 1. 会话
        let conversationVC = FYSesstionListViewController()
        let conversationNav = NavigationController(rootViewController: conversationVC)
        conversationNav.tabBarItem = UITabBarItem(
            title: "会话",
            image: R.image.ic_tabbar01_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar01_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 2. 群组
        let groupsVC = FYChatRoomListViewController()
        let groupsNav = NavigationController(rootViewController: groupsVC)
        groupsNav.tabBarItem = UITabBarItem(
            title: "群组",
            image: R.image.ic_tabbar02_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar02_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 3. 好友
        let contactsVC = FYContactsListViewController()
        let contactsNav = NavigationController(rootViewController: contactsVC)
        contactsNav.tabBarItem = UITabBarItem(
            title: "好友",
            image: R.image.ic_tabbar03_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar03_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 4. 我
        let profileVC = FYMineViewController()
        let profileNav = NavigationController(rootViewController: profileVC)
        profileNav.tabBarItem = UITabBarItem(
            title: "我",
            image: R.image.ic_tabbar04_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar04_selected()?.withRenderingMode(.alwaysOriginal)
        )

        viewControllers = [conversationNav, groupsNav, contactsNav, profileNav]
    }

    private func bindUnreadBadge() {
        container.conversationRepository.observeTotalUnreadCount()
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] count in
                guard let self = self, let firstItem = self.tabBar.items?.first else { return }
                if count > 0 {
                    firstItem.badgeValue = count > 99 ? "99+" : "\(count)"
                    firstItem.badgeColor = UIColor.colorWithHexStr("FA5151")
                } else {
                    firstItem.badgeValue = nil
                }
            })
            .disposed(by: disposeBag)
    }
}
