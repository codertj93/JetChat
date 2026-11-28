//
//  CoreExtensions.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

extension Date {
    /// 统一毫秒级时间戳字符串
    public var timestampString: String {
        return "\(Int64(timeIntervalSince1970 * 1000))"
    }

    /// 会话列表人性化时间格式展示
    public var friendlyConversationText: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            return formatter.string(from: self)
        } else if calendar.isDateInYesterday(self) {
            return "昨天"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM/dd"
            return formatter.string(from: self)
        }
    }
}

extension Collection {
    /// 安全越界下标访问
    public subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
