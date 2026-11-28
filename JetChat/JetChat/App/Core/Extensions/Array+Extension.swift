//
//  Array+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/5/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation

extension Array {

    /// 序列化为 JSON 字符串
    public func toJSONString() -> String {
        guard JSONSerialization.isValidJSONObject(self),
              let data = try? JSONSerialization.data(withJSONObject: self, options: .prettyPrinted) else {
            return "[]"
        }
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    /// 序列化为 Data
    public func toData() -> Data {
        guard JSONSerialization.isValidJSONObject(self),
              let data = try? JSONSerialization.data(withJSONObject: self, options: .prettyPrinted) else {
            return Data("[]".utf8)
        }
        return data
    }
}

extension Array where Element: Hashable {

    /// 数组有序去重
    public var unique: [Element] {
        var set = Set<Element>()
        set.reserveCapacity(count)
        return filter { set.insert($0).inserted }
    }
}
