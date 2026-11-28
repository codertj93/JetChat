//
//  UIViewController+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

extension UIViewController {

    /// 快捷返回上一级页面
    @objc public func back(_ animated: Bool = true) {
        navigationController?.popViewController(animated: animated)
    }

    /// 递归获取当前正在顶层展示的视图控制器
    public class func currentViewController(controller: UIViewController? = kActiveWindow?.rootViewController) -> UIViewController? {
        if let navigationController = controller as? UINavigationController {
            return currentViewController(controller: navigationController.visibleViewController)
        }
        if let tabBarController = controller as? UITabBarController {
            if let selected = tabBarController.selectedViewController {
                return currentViewController(controller: selected)
            }
        }
        if let presented = controller?.presentedViewController {
            return currentViewController(controller: presented)
        }
        return controller
    }
}
