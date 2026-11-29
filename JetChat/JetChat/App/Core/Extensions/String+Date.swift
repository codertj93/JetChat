//
//  String+Date.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation

fileprivate enum SharedDateFormatters {
    static let standard: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    static let monthDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "MM-dd"
        return formatter
    }()
}

extension Date {

    /// 生成数据库统一使用的秒级格式化时间字符串（`yyyy-MM-dd HH:mm:ss`）
    var chatTimestampString: String {
        SharedDateFormatters.standard.string(from: self)
    }

    /// 统一毫秒级时间戳字符串
    public var timestampString: String {
        return "\(Int64(timeIntervalSince1970 * 1000))"
    }
}

extension String {

    /// 将标准时间字符串（`yyyy-MM-dd HH:mm:ss`）转为秒级时间戳字符串
    func stringToTimeStamp() -> String {
        guard let date = SharedDateFormatters.standard.date(from: self) else {
            return "0"
        }
        return String(Int(date.timeIntervalSince1970))
    }

    /// 会话列表 24 小时制人性化时间与星期展示
    func detailDate24Week(time: Double, format: String = "yyyy-MM-dd HH:mm:ss") -> String {
        let timeInterval = TimeInterval(time / 1000.0)
        let conformTimeDate = Date(timeIntervalSince1970: timeInterval)
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.timeZone = TimeZone(secondsFromGMT: +28800) ?? .current
        calendar.firstWeekday = 1

        let unitFlags: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .weekday, .weekOfYear]
        let comp = calendar.dateComponents(unitFlags, from: conformTimeDate)
        let hour = String(format: "%02d", comp.hour ?? 0)
        let minute = String(format: "%02d", comp.minute ?? 0)

        let timeWeek = calendar.component(.weekOfYear, from: conformTimeDate)
        let systimeWeek = calendar.component(.weekOfYear, from: Date())

        if calendar.isDateInToday(conformTimeDate) {
            return AppStrings.dateToday + " \(hour):\(minute)"
        } else if calendar.isDateInYesterday(conformTimeDate) {
            return AppStrings.dateYesterday + " \(hour):\(minute)"
        } else if timeWeek == systimeWeek {
            let weeks = [
                AppStrings.dateSunday,
                AppStrings.dateMonday,
                AppStrings.dateTuesday,
                AppStrings.dateWednesday,
                AppStrings.dateThursday,
                AppStrings.dateFriday,
                AppStrings.dateSaturday
            ]
            let weekdayIndex = max(1, min(7, comp.weekday ?? 1)) - 1
            return weeks[weekdayIndex]
        } else {
            return SharedDateFormatters.monthDay.string(from: conformTimeDate)
        }
    }
}

