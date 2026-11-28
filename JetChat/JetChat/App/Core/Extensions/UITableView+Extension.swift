//
//  UITableView+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/6/12.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

public extension UITableView {

    /// 快速滚动到首行
    func scrollToFirst(at scrollPosition: UITableView.ScrollPosition = .top, animated: Bool = true) {
        guard numberOfSections > 0, numberOfRows(inSection: 0) > 0 else { return }
        let indexPath = IndexPath(item: 0, section: 0)
        scrollToRow(at: indexPath, at: scrollPosition, animated: animated)
    }

    /// 快速滚动到末尾行
    func scrollToLast(at scrollPosition: UITableView.ScrollPosition = .bottom, animated: Bool = true) {
        guard numberOfSections > 0 else { return }
        let lastSection = numberOfSections - 1
        let rowCount = numberOfRows(inSection: lastSection)
        guard rowCount > 0 else { return }
        let lastIndexPath = IndexPath(item: rowCount - 1, section: lastSection)
        scrollToRow(at: lastIndexPath, at: scrollPosition, animated: animated)
    }

    /// 注册 Cell 类
    func register<T: UITableViewCell>(_ cellClass: T.Type) {
        let identifier = String(describing: cellClass)
        register(cellClass, forCellReuseIdentifier: identifier)
    }

    /// 安全出队可复用 Cell
    func dequeueReusableCell<T: UITableViewCell>(_ cellClass: T.Type, for indexPath: IndexPath) -> T {
        let identifier = String(describing: cellClass)
        guard let cell = dequeueReusableCell(withIdentifier: identifier, for: indexPath) as? T else {
            fatalError("无法出队标识为 \(identifier) 的 UITableViewCell")
        }
        return cell
    }
}
