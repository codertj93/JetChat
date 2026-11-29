//
//  Array+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/5/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation

extension Array where Element: Hashable {

    /// 数组有序去重
    public var unique: [Element] {
        var set = Set<Element>()
        set.reserveCapacity(count)
        return filter { set.insert($0).inserted }
    }
}
