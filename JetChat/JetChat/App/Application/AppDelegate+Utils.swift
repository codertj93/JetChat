//
//  AppDelegate+Utils.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation
import UIKit
import IQKeyboardManagerSwift
import SnapKit
import Localize_Swift
import RxSwift
import RxCocoa
import NSObject_Rx
import SwifterSwift
import SwiftTheme
import WidgetKit
import Kingfisher

extension AppDelegate {

    // MARK: - AppearanceSetting
    func appearanceSetting() {
        UIScrollView.appearance().contentInsetAdjustmentBehavior = .never
        UITableView.appearance().contentInsetAdjustmentBehavior = .never
        UICollectionView.appearance().contentInsetAdjustmentBehavior = .never
    }

    // MARK: - 设置窗口根控制器
    func setupViewController(in window: UIWindow) {
        self.window = window
        window.backgroundColor = UIColor.white

        let tabBar = MainTabBarController(container: AppContainer.shared)
        window.rootViewController = tabBar
        window.makeKeyAndVisible()
        setupFPSStatus()
    }

    // MARK: - 键盘管理
    func keyboardManager() {
        //开启键盘监听
        IQKeyboardManager.shared.enable = true
        //控制点击背景是否收起键盘
        IQKeyboardManager.shared.shouldResignOnTouchOutside = true
        //控制键盘上的工具条文字颜色是否用户自定义
        IQKeyboardManager.shared.shouldToolbarUsesTextFieldTintColor = true
        //IQKeyboardManager.sharedManager().shouldToolbarUsesTextFieldTintColor = true
        //将右边Done改成完成
        //IQKeyboardManager.shared.toolbarDoneBarButtonItemText = "完成"
        // 控制是否显示键盘上的工具条
        IQKeyboardManager.shared.enableAutoToolbar = true
        //最新版的设置键盘的returnKey的关键字 ,可以点击键盘上的next键，自动跳转到下一个输入框，最后一个输入框点击完成，自动收起键盘
        IQKeyboardManager.shared.toolbarManageBehaviour = .byPosition
    }

    func configTheme() {
        ThemeCenter.shared.applyTheme(mode: lastThemeMode)
    }

    /// 合并短时间内的 Widget 刷新请求，避免连续消息触发重复扩展启动。
    /// - Parameter immediately: 进入后台时立即提交，其他业务场景默认做轻量防抖。
    func reloadWidgetData(immediately: Bool = false) {
        pendingWidgetReload?.cancel()
        let workItem = DispatchWorkItem {
            WidgetCenter.shared.reloadTimelines(ofKind: "JetChatWidget")
        }
        pendingWidgetReload = workItem
        if immediately {
            workItem.perform()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: workItem)
        }
    }

    // FPS 状态实时监控（DEBUG 模式下常驻屏幕中间靠右，悬浮可自由拖拽并自动弹性吸附左右屏幕边缘）
    func setupFPSStatus() {
#if DEBUG
        let targetWindow = self.window ?? kActiveWindow ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        guard let window = targetWindow else { return }
        if fpsLabel.superview !== window {
            fpsLabel.removeFromSuperview()
            fpsLabel.translatesAutoresizingMaskIntoConstraints = true

            let widgetWidth: CGFloat = 65
            let widgetHeight: CGFloat = 26
            let margin: CGFloat = 10
            let rightSafe = window.safeAreaInsets.right
            let initialX = window.bounds.width - widgetWidth - (rightSafe > 0 ? rightSafe : margin)
            let initialY = max(window.safeAreaInsets.top + 20, (window.bounds.height - widgetHeight) * 0.5)

            fpsLabel.frame = CGRect(x: initialX, y: initialY, width: widgetWidth, height: widgetHeight)
            window.addSubview(fpsLabel)
        }
        window.bringSubviewToFront(fpsLabel)
#endif
    }

    /// 配置全局图片缓存策略：设置内存上限、数量限制与后台自动释放
    func configKingfisherCache() {
        let cache = ImageCache.default
        // 限制内存缓存上限为 80MB，最多 120 张，5 分钟未访问过期
        cache.memoryStorage.config.totalCostLimit = 80 * 1024 * 1024
        cache.memoryStorage.config.countLimit = 120
        cache.memoryStorage.config.expiration = .seconds(300)
        // 限制磁盘缓存上限为 500MB，7 天过期
        cache.diskStorage.config.sizeLimit = 500 * 1024 * 1024
        cache.diskStorage.config.expiration = .days(7)
        // 进入后台清理过期内存缓存
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { _ in
            cache.cleanExpiredMemoryCache()
        }
    }

    func appInitializes() {
        configTheme()
        configKingfisherCache()
        keyboardManager()
        appearanceSetting()
        LanguageManager.manager.initConfig()
    }
}


extension AppDelegate {

    /// 获取window当前导航控制器
    public var currentViewController: UIViewController? {
        guard let rootVC = kActiveWindow?.rootViewController else {
            return nil
        }
        return rootVC
    }
}


