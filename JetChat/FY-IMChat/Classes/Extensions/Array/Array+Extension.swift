//
//  NSArray+Extension.swift
//  EmiotAppCode
//
//  Created by Jett on 2017/5/27.
//  Copyright © 2017年 Zehuihong. All rights reserved.
//

import UIKit


extension Array {
    
    subscript (safe index:Int) -> Element?{
        return (0..<count).contains(index) ? self[index] : nil
    }
    
    func toJSONString() -> String {
        guard JSONSerialization.isValidJSONObject(self),
              let data = try? JSONSerialization.data(
                withJSONObject: self,
                options: .prettyPrinted
              ) else {
            return "[]"
        }
        return String(data: data, encoding: .utf8) ?? "[]"
    }
    
    func toData() -> Data {
        guard JSONSerialization.isValidJSONObject(self),
              let data = try? JSONSerialization.data(
                withJSONObject: self,
                options: .prettyPrinted
              ) else {
            return Data("[]".utf8)
        }
        return data
    }
}

extension Array where Element: Hashable {
    
    // 数组去重处理
    var unique:[Element] {
        var uniq = Set<Element>()
        uniq.reserveCapacity(self.count)
        return self.filter {
            return uniq.insert($0).inserted
        }
    }
}

