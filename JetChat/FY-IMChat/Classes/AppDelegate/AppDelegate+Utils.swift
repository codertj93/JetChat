//
//  AppDelegate+Utils.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation
import UIKit
import Reachability
import IQKeyboardManagerSwift
import SnapKit
import Localize_Swift
import RxSwift
import RxCocoa
import NSObject_Rx
import SwifterSwift
import SwiftTheme
import WidgetKit

extension AppDelegate {

    // MARK: - NetworkStatusListener
    // 开始网络连接状态监听
    func networkStatusListener() {
        guard let reachability = reachability else { return }
        NotificationCenter.default.addObserver(self, selector: #selector(reachabilityChanged(note:)), name: .reachabilityChanged, object: reachability)
        do {
            try reachability.startNotifier()
        } catch {
            fyLogError("网络状态监听启动失败：\(error.localizedDescription)")
        }
    }

    @objc func reachabilityChanged(note: NSNotification) {
        guard let curReachability = note.object as? Reachability else { return }
        switch curReachability.connection {
        case .wifi:
            fyLogInfo("网络状态：Wi-Fi")
        case .cellular:
            fyLogInfo("网络状态：蜂窝网络")
        case .unavailable:
            fyLogInfo("网络状态：不可用")
            showReachability("当前网络已断开".rLocalized())
        }
    }

    func showReachability(_ message: String) {
        MBHUD.showImageError(message)
    }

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
        FYThemeCenter.shared.applyTheme(mode: lastThemeMode)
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

    // FPS
    func setupFPSStatus() {
#if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-ShowFPS") else { return }
        guard let window = kActiveWindow else { return }
        if fpsLabel.superview !== window {
            fpsLabel.removeFromSuperview()
            window.addSubview(fpsLabel)
            NSLayoutConstraint.activate([
                fpsLabel.trailingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.trailingAnchor, constant: -12),
                fpsLabel.topAnchor.constraint(equalTo: window.safeAreaLayoutGuide.topAnchor, constant: 8),
                fpsLabel.widthAnchor.constraint(equalToConstant: 70),
                fpsLabel.heightAnchor.constraint(equalToConstant: 30)
            ])
        }
        window.bringSubviewToFront(fpsLabel)
#endif
    }

    func appInitializes() {
        configTheme()
        keyboardManager()
        appearanceSetting()
        networkStatusListener()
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


