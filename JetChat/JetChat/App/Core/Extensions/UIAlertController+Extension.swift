//
//  UIAlertController+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

extension UIAlertController {

    /// 显示确认与取消操作弹窗
    public static func show(
        title: String?,
        message: String?,
        confirmTitle: String = L10n.confirm,
        cancelTitle: String = L10n.cancel,
        from viewController: UIViewController,
        confirmHandler: (() -> Void)? = nil,
        cancelHandler: (() -> Void)? = nil
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let cancelAction = UIAlertAction(title: cancelTitle, style: .cancel) { _ in
            cancelHandler?()
        }
        let confirmAction = UIAlertAction(title: confirmTitle, style: .default) { _ in
            confirmHandler?()
        }
        alert.addAction(cancelAction)
        alert.addAction(confirmAction)
        viewController.present(alert, animated: true, completion: nil)
    }

    /// 仅带确认按钮的提示弹窗
    public static func showNotice(
        title: String?,
        message: String?,
        confirmTitle: String = L10n.confirm,
        from viewController: UIViewController,
        handler: (() -> Void)? = nil
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let action = UIAlertAction(title: confirmTitle, style: .default) { _ in
            handler?()
        }
        alert.addAction(action)
        viewController.present(alert, animated: true, completion: nil)
    }

    /// 自定义样式的双操作 Alert
    public static func customAlert(
        title: String,
        message: String,
        confirm: String,
        cancel: String,
        vc: UIViewController,
        confirmBlock: @escaping () -> Void,
        cancelBlock: @escaping () -> Void
    ) {
        show(
            title: title,
            message: message,
            confirmTitle: confirm,
            cancelTitle: cancel,
            from: vc,
            confirmHandler: confirmBlock,
            cancelHandler: cancelBlock
        )
    }
}
