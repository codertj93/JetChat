//
//  AppDelegate.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import Reachability
import WCDBSwift

@UIApplicationMain
/// 应用程序主代理，负责全局生命周期调度、网络监听、主题初始化与深链接分发。
class AppDelegate: UIResponder, UIApplicationDelegate {

    /// 单例
    static var app: AppDelegate {
        guard let delegate = UIApplication.shared.delegate as? AppDelegate else {
            preconditionFailure("UIApplication delegate 类型与 AppDelegate 不一致")
        }
        return delegate
    }

    let reachability = try? Reachability()

    var window: UIWindow?
    var pendingWidgetReload: DispatchWorkItem?

    var lastThemeMode: AppThemeMode {
        return ThemeCenter.shared.currentTheme
    }

    /// fps
    public lazy var fpsLabel: FPSLabel = {
        let label = FPSLabel(frame: CGRect(x: 0, y: 0, width: 65, height: 26))
        return label
    }()

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        appInitializes()
        _ = DatabaseProvider.shared

        return true
    }

    // 接收Widget点击交互
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        handleOpenURL(url)
        return true
    }

    /// 处理 Widget 深链，AppDelegate 与 SceneDelegate 共用同一套路由逻辑。
    func handleOpenURL(_ url: URL) {
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let queryChatId = components.queryItems?.first(where: { $0.name == "chatId" })?.value?.int {
            openWidgetChat(chatId: queryChatId)
            return
        }
        if url.absoluteString.contains("chatId") {
            let chatObjc = url.absoluteString.components(separatedBy: "=")
            if let chatId = chatObjc.last?.int {
                appLogInfo("Widget 深链解析 chatId=\(chatId)")
                openWidgetChat(chatId: chatId)
            }
        }
    }

    // MARK: - Widget

    private func openWidgetChat(chatId: Int) {
        guard chatId > 0 else { return }

        let chatModel = DBQueryHelper.shared.qureyFromChatId(chatId)
        guard chatModel.uid != nil else { return }

        if let tabbar = AppDelegate.app.window?.rootViewController as? UITabBarController,
           let nav = tabbar.viewControllers?[tabbar.selectedIndex] as? UINavigationController {
            if let currentChatVC = nav.topViewController as? ChatViewController,
               currentChatVC.chatModel?.uid == chatId {
                return
            }
            let chatVc = ChatViewController(chatModel: chatModel)
            nav.pushViewController(chatVc, animated: false)
        }
    }

    deinit {
        reachability?.stopNotifier()
        NotificationCenter.default.removeObserver(self, name: .reachabilityChanged, object: reachability)
    }
}



