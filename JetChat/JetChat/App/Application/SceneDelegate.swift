//
//  SceneDelegate.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 负责 UIKit Scene Lifecycle 下的窗口创建与前台状态同步。
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        AppDelegate.app.setupViewController(in: window)
        self.window = window
        AppDelegate.app.setupFPSStatus()

        if let widgetURL = connectionOptions.urlContexts.first?.url {
            // 冷启动时系统通过 connectionOptions 下发 Widget 深链，延后一拍等待根视图完成布局。
            DispatchQueue.main.async {
                AppDelegate.app.handleOpenURL(widgetURL)
            }
        }
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        AppDelegate.app.setupFPSStatus()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // 仅在数据已经稳定落盘后刷新一次，避免前后台切换期间多次重建时间线。
        AppDelegate.app.reloadWidgetData(immediately: true)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        AppDelegate.app.handleOpenURL(url)
    }
}
