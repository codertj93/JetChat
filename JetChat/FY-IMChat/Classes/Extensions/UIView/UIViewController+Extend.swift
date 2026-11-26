//
//  UIViewController+Extend.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import Foundation

extension UINavigationController {
    /// 纯 Swift 实现按类名或类型从导航栈中移除指定控制器（替代 Objective-C `UINavigationController+Extensions.h/.m`）
    func remove(withName vcClassName: String) {
        viewControllers.removeAll { vc in
            let fullClassName = NSStringFromClass(type(of: vc))
            return fullClassName == vcClassName || fullClassName.hasSuffix(".\(vcClassName)") || fullClassName.contains(vcClassName)
        }
    }
}

extension UIViewController {

    /// Configuration back
    @objc func back(_ animated: Bool = true) {
        navigationController?.popViewController(animated: animated)
    }

    // Get currentController
    class func currentViewController(controller: UIViewController? = kActiveWindow?.rootViewController) -> UIViewController? {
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

