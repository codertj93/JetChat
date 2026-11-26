//
//  FYBaseTabBarController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import SwiftTheme

/// 应用主框架 TabBar 控制器
/// - Note:
///   1. 适配 iOS 26 悬浮胶囊 TabBar 样式（Liquid Glass 毛玻璃悬浮胶囊 + 连续圆角曲线），兼容 iOS 17.6 ~ iOS 26 及 iPhone Duo 折叠/展开宽屏。
///   2. 遵循极简交互规范，移除点击 TabItem 时的额外缩放脉冲动画，保留系统原生无延迟切换体验。
class FYBaseTabBarController: UITabBarController {

    // MARK: - Properties

    /// 悬浮胶囊背景毛玻璃容器（在 iOS 17.6 ~ iOS 25 下提供与 iOS 26 一致的悬浮胶囊视觉效果）
    private lazy var floatingCapsuleView: UIVisualEffectView = {
        let blurEffect = UIBlurEffect(style: .systemChromeMaterial)
        let effectView = UIVisualEffectView(effect: blurEffect)
        effectView.isUserInteractionEnabled = false
        effectView.layer.cornerRadius = 25.0
        effectView.layer.cornerCurve = .continuous
        effectView.layer.masksToBounds = true
        effectView.layer.borderWidth = 0.5
        effectView.layer.theme.borderColor = themed { $0.FYColor_BorderColor_V2.withAlphaComponent(0.35).cgColor }
        effectView.contentView.theme.backgroundColor = themed { $0.FYColor_Tab_BackgroundColor.withAlphaComponent(0.66) }
        return effectView
    }()

    /// 悬浮胶囊外层柔和投影容器
    private lazy var floatingShadowView: UIView = {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 6)
        view.layer.shadowRadius = 16
        view.layer.shadowOpacity = 0.12
        return view
    }()

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()

        configureTabBarAppearance()
        setupChildViewControllers()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutFloatingTabBarCapsule()
    }

    // MARK: - TabBar Configuration (iOS 26 Floating Capsule Style)

    /// 配置支持 SwiftTheme 动态换肤与 iOS 26 悬浮胶囊样式的 TabBar 外观
    private func configureTabBarAppearance() {
        tabBar.isTranslucent = true
        tabBar.tintColor = .tabBarTitleSelectColor()
        tabBar.unselectedItemTintColor = .tabBarTitleNormalColor()

        if #available(iOS 26.0, *) {
            // iOS 26 原生悬浮胶囊 TabBar 行为配置
            self.mode = .tabBar
            self.tabBarMinimizeBehavior = .automatic
        }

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

        let makeAppearance: (UIColor, UIBlurEffect.Style) -> UITabBarAppearance = { bgColor, blurStyle in
            let appearance = UITabBarAppearance()
            if #available(iOS 26.0, *) {
                // iOS 26 原生悬浮胶囊材质
                appearance.configureWithDefaultBackground()
                appearance.backgroundEffect = UIBlurEffect(style: blurStyle)
                appearance.backgroundColor = bgColor.withAlphaComponent(0.72)
            } else {
                // iOS 17.6 ~ 18.x 使用透明底色配合自定义悬浮毛玻璃胶囊视图
                appearance.configureWithTransparentBackground()
                appearance.backgroundColor = .clear
            }
            appearance.shadowColor = .clear
            appearance.shadowImage = UIImage()

            applyItemAppearance(appearance.stackedLayoutAppearance)
            applyItemAppearance(appearance.inlineLayoutAppearance)
            applyItemAppearance(appearance.compactInlineLayoutAppearance)
            return appearance
        }

        let lightAppearance = makeAppearance(ThemeType.lightTheme.FYColor_Tab_BackgroundColor, .systemChromeMaterialLight)
        let darkAppearance = makeAppearance(ThemeType.darkTheme.FYColor_Tab_BackgroundColor, .systemChromeMaterialDark)
        let tabAppearancePicker = ThemeTabBarAppearancePicker(appearances: lightAppearance, darkAppearance)

        tabBar.theme_standardAppearance = tabAppearancePicker
        tabBar.theme_scrollEdgeAppearance = tabAppearancePicker

        if #unavailable(iOS 26.0) {
            setupCustomFloatingCapsuleIfNeeded()
        }
    }

    /// 在 iOS 17.6 ~ iOS 18 系统下注入悬浮胶囊毛玻璃背景层，实现与 iOS 26 一致的悬浮视觉样式
    private func setupCustomFloatingCapsuleIfNeeded() {
        guard floatingCapsuleView.superview == nil else { return }
        tabBar.backgroundColor = .clear
        tabBar.insertSubview(floatingShadowView, at: 0)
        floatingShadowView.addSubview(floatingCapsuleView)
    }

    /// 计算并更新悬浮胶囊的几何尺寸（自适应普通屏幕与 iPhone Duo 展开宽屏）
    private func layoutFloatingTabBarCapsule() {
        if #available(iOS 26.0, *) {
            // iOS 26 由系统原生渲染悬浮胶囊层
            return
        }
        guard floatingShadowView.superview != nil else { return }

        let barBounds = tabBar.bounds
        guard barBounds.width > 0, barBounds.height > 0 else { return }

        let horizontalInset: CGFloat = isIPhoneDuoUnfolded ? max(48.0, (barBounds.width - 480.0) * 0.5) : 20.0
        let capsuleHeight: CGFloat = 50.0
        let capsuleWidth = max(200.0, barBounds.width - horizontalInset * 2)
        let bottomSafe = tabBar.safeAreaInsets.bottom
        let capsuleY: CGFloat = bottomSafe > 0 ? max(0, barBounds.height - bottomSafe - capsuleHeight + 2.0) : max(0, (barBounds.height - capsuleHeight) * 0.5)

        let capsuleFrame = CGRect(x: horizontalInset, y: capsuleY, width: capsuleWidth, height: capsuleHeight)
        floatingShadowView.frame = capsuleFrame
        floatingCapsuleView.frame = floatingShadowView.bounds
        floatingCapsuleView.layer.cornerRadius = capsuleHeight * 0.5
        floatingShadowView.layer.shadowPath = UIBezierPath(
            roundedRect: floatingShadowView.bounds,
            cornerRadius: capsuleHeight * 0.5
        ).cgPath

        tabBar.sendSubviewToBack(floatingShadowView)
    }

    // MARK: - Child ViewControllers

    /// 构建主界面四大业务模块根控制器
    private func setupChildViewControllers() {
        let sessionVC = FYSesstionListViewController()
        addChildModule(
            sessionVC,
            title: "会话".rLocalized(),
            image: R.image.ic_tabbar01_normal() ?? UIImage(),
            selectedImage: R.image.ic_tabbar01_selected() ?? UIImage()
        )

        let groupVC = FYChatRoomListViewController()
        addChildModule(
            groupVC,
            title: "群组".rLocalized(),
            image: R.image.ic_tabbar02_normal() ?? UIImage(),
            selectedImage: R.image.ic_tabbar02_selected() ?? UIImage()
        )

        let contactsVC = FYContactsListViewController()
        addChildModule(
            contactsVC,
            title: "好友".rLocalized(),
            image: R.image.ic_tabbar03_normal() ?? UIImage(),
            selectedImage: R.image.ic_tabbar03_selected() ?? UIImage()
        )

        let mineVC = FYMineViewController()
        addChildModule(
            mineVC,
            title: "我".rLocalized(),
            image: R.image.ic_tabbar04_normal() ?? UIImage(),
            selectedImage: R.image.ic_tabbar04_selected() ?? UIImage()
        )
    }

    /// 封装子控制器并注入导航栈与 TabBarItem
    private func addChildModule(
        _ rootVC: UIViewController,
        title: String,
        image: UIImage,
        selectedImage: UIImage
    ) {
        rootVC.title = title
        rootVC.tabBarItem.title = title
        rootVC.tabBarItem.image = UIImage.imageWithRenderingMode(image)
        rootVC.tabBarItem.selectedImage = UIImage.imageWithRenderingMode(selectedImage)

        let nav = FYBaseNavigationController(rootViewController: rootVC)
        addChild(nav)
    }
}
