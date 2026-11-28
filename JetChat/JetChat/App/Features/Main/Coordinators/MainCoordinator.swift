//
//  MainCoordinator.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 主协调器：负责协调四大核心 Tab 导航树与深链接路由分发
public final class MainCoordinator: Coordinator {

    public var childCoordinators: [Coordinator] = []
    public let navigationController: UINavigationController

    private let window: UIWindow
    private let container: AppContainerType
    public private(set) var tabBarController: MainTabBarController?

    public init(window: UIWindow, container: AppContainerType = AppContainer.shared) {
        self.window = window
        self.container = container
        self.navigationController = NavigationController()
    }

    public func start() {
        let tabBar = MainTabBarController(container: container)
        self.tabBarController = tabBar
        window.rootViewController = tabBar
        window.makeKeyAndVisible()
    }

    /// 深链接或外部通知唤起指定聊天会话
    public func navigateToChat(chatId: Int) {
        tabBarController?.selectedIndex = 0
        // 通知会话列表打开对应会话
        NotificationCenter.default.post(name: NSNotification.Name("kOpenChatSessionNotification"), object: chatId)
    }
}
