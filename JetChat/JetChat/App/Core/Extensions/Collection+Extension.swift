//
//  Collection+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

extension Collection {

    /// 安全越界下标访问：索引超出有效范围时安全返回 nil
    public subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
