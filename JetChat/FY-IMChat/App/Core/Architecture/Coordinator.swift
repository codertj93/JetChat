//
//  Coordinator.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 协调器协议（Coordinator Pattern）
/// 负责页面的实例化、依赖注入、流转与导航分发，解除 ViewController 之间的硬编码强耦合。
public protocol Coordinator: AnyObject {
    
    /// 子协调器集合（防止提早释放）
    var childCoordinators: [Coordinator] { get set }
    
    /// 当前所持有的导航控制器
    var navigationController: UINavigationController { get }

    /// 启动协调器并展示目标控制器
    func start()
}

public extension Coordinator {
    
    /// 添加子协调器
    func addChild(_ coordinator: Coordinator) {
        if !childCoordinators.contains(where: { $0 === coordinator }) {
            childCoordinators.append(coordinator)
        }
    }

    /// 移除子协调器
    func removeChild(_ coordinator: Coordinator?) {
        guard let coordinator = coordinator else { return }
        childCoordinators.removeAll { $0 === coordinator }
    }
}
