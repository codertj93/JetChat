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
import Localize_Swift

/// 现代架构主 TabBar 控制器。
/// 完美适配 iOS 26 悬浮胶囊 TabBar 样式（Liquid Glass 毛玻璃悬浮胶囊 + 连续圆角曲线），
/// 兼容 iOS 17.6 ~ iOS 26 及 iPhone Duo 折叠/展开宽屏，并具备未读角标自动响应式刷新。
public final class MainTabBarController: UITabBarController {

    // MARK: - Properties

    private let container: AppContainerType
    private let disposeBag = DisposeBag()

    /// 悬浮胶囊背景毛玻璃容器（提供 iOS 26 Liquid Glass 悬浮胶囊视觉效果）
    private lazy var floatingCapsuleView: UIVisualEffectView = {
        let blurEffect = UIBlurEffect(style: .systemChromeMaterial)
        let effectView = UIVisualEffectView(effect: blurEffect)
        effectView.isUserInteractionEnabled = false
        effectView.layer.cornerRadius = 28.0
        effectView.layer.cornerCurve = .continuous
        effectView.layer.masksToBounds = true
        effectView.layer.borderWidth = 0.5
        effectView.layer.theme.borderColor = themed { $0.borderColor2.withAlphaComponent(0.35).cgColor }
        effectView.contentView.theme.backgroundColor = themed { $0.tabBackgroundColor.withAlphaComponent(0.66) }
        return effectView
    }()

    /// 悬浮胶囊外层柔和投影容器
    private lazy var floatingShadowView: UIView = {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 4)
        view.layer.shadowRadius = 12
        view.layer.shadowOpacity = 0.08
        return view
    }()

    // MARK: - Initializer

    public init(container: AppContainerType = AppContainer.shared) {
        self.container = container
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Life Cycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        configureTabBarAppearance()
        setupViewControllers()
        bindUnreadBadge()
        bindLanguageChange()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutFloatingTabBarCapsule()
    }

    // MARK: - Appearance & Floating Capsule

    private func configureTabBarAppearance() {
        tabBar.isTranslucent = true
        tabBar.tintColor = .tabBarTitleSelectColor()
        tabBar.unselectedItemTintColor = .tabBarTitleNormalColor()
        tabBar.backgroundColor = .clear
        tabBar.backgroundImage = UIImage()
        tabBar.shadowImage = UIImage()

        let normalAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .medium),
            .foregroundColor: UIColor.tabBarTitleNormalColor()
        ]
        let selectedAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: UIColor.tabBarTitleSelectColor()
        ]

        let applyItemAppearance: (UITabBarItemAppearance) -> Void = { itemAppearance in
            itemAppearance.normal.titleTextAttributes = normalAttr
            itemAppearance.selected.titleTextAttributes = selectedAttr
            itemAppearance.normal.titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -2)
            itemAppearance.selected.titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -2)
        }

        let appearance = UITabBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = .clear
        appearance.shadowColor = .clear
        appearance.shadowImage = UIImage()

        applyItemAppearance(appearance.stackedLayoutAppearance)
        applyItemAppearance(appearance.inlineLayoutAppearance)
        applyItemAppearance(appearance.compactInlineLayoutAppearance)

        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance

        setupCustomFloatingCapsuleIfNeeded()
    }

    private func setupCustomFloatingCapsuleIfNeeded() {
        guard floatingCapsuleView.superview == nil else { return }
        tabBar.insertSubview(floatingShadowView, at: 0)
        floatingShadowView.addSubview(floatingCapsuleView)
    }

    private func layoutFloatingTabBarCapsule() {
        guard floatingShadowView.superview != nil else { return }

        let barBounds = tabBar.bounds
        guard barBounds.width > 0, barBounds.height > 0 else { return }

        let horizontalInset: CGFloat = isIPhoneDuoUnfolded ? max(48.0, (barBounds.width - 480.0) * 0.5) : 16.0
        let capsuleHeight: CGFloat = 56.0
        let capsuleWidth = max(200.0, barBounds.width - horizontalInset * 2)
        let capsuleY: CGFloat = 2.0

        let capsuleFrame = CGRect(x: horizontalInset, y: capsuleY, width: capsuleWidth, height: capsuleHeight)
        floatingShadowView.frame = capsuleFrame
        floatingCapsuleView.frame = floatingShadowView.bounds
        floatingCapsuleView.layer.cornerRadius = 28.0
        floatingShadowView.layer.shadowPath = UIBezierPath(
            roundedRect: floatingShadowView.bounds,
            cornerRadius: 28.0
        ).cgPath

        tabBar.sendSubviewToBack(floatingShadowView)

        // 调整 TabBar items 相对胶囊居中
        let items = tabBar.subviews.filter { String(describing: type(of: $0)).contains("UITabBarButton") }
        for item in items {
            var f = item.frame
            f.origin.y = capsuleY + 2.0
            f.size.height = capsuleHeight - 4.0
            item.frame = f
        }
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate { [weak self] _ in
            self?.layoutFloatingTabBarCapsule()
        }
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #available(iOS 13.0, *) {
            if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
                if ThemeCenter.shared.currentTheme == .system {
                    ThemeCenter.shared.applyTheme(mode: .system)
                }
            }
        }
    }

    // MARK: - ViewControllers & Badge

    private func setupViewControllers() {
        // 1. 会话
        let conversationVC = ConversationListViewController()
        let conversationNav = NavigationController(rootViewController: conversationVC)
        conversationNav.tabBarItem = UITabBarItem(
            title: AppStrings.tabConversation,
            image: R.image.ic_tabbar01_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar01_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 2. 群组
        let groupsVC = GroupListViewController()
        let groupsNav = NavigationController(rootViewController: groupsVC)
        groupsNav.tabBarItem = UITabBarItem(
            title: AppStrings.tabGroup,
            image: R.image.ic_tabbar02_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar02_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 3. 好友
        let contactsVC = ContactsListViewController()
        let contactsNav = NavigationController(rootViewController: contactsVC)
        contactsNav.tabBarItem = UITabBarItem(
            title: AppStrings.tabContacts,
            image: R.image.ic_tabbar03_normal()?.withRenderingMode(.alwaysOriginal),
            selectedImage: R.image.ic_tabbar03_selected()?.withRenderingMode(.alwaysOriginal)
        )

        // 4. 我
        let profileVC = ProfileViewController()
        let profileNav = NavigationController(rootViewController: profileVC)
        profileNav.tabBarItem = UITabBarItem(
            title: AppStrings.tabProfile,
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

    private func bindLanguageChange() {
        NotificationCenter.default.rx
            .notification(Notification.Name(LCLLanguageChangeNotification))
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] _ in
                self?.updateTabBarTitles()
            })
            .disposed(by: disposeBag)
    }

    private func updateTabBarTitles() {
        guard let items = tabBar.items, items.count >= 4 else { return }
        items[0].title = AppStrings.tabConversation
        items[1].title = AppStrings.tabGroup
        items[2].title = AppStrings.tabContacts
        items[3].title = AppStrings.tabProfile
    }
}
