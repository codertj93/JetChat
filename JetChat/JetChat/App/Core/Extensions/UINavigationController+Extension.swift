//
//  UINavigationController+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

extension UINavigationController {

    /// 按类名从导航栈中安全移除指定控制器
    public func remove(withName vcClassName: String) {
        viewControllers.removeAll { vc in
            let fullClassName = NSStringFromClass(type(of: vc))
            return fullClassName == vcClassName || fullClassName.hasSuffix(".\(vcClassName)") || fullClassName.contains(vcClassName)
        }
    }
}
