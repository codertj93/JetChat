//
//  String+Date.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import Foundation
import SwiftDate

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

extension String {

    /// 通用时间 HH:mm MM-dd
    ///
    /// - Returns: 本地时间
    func commonDateString() -> String? {
        let region = Region.current
        let update = self.toISODate(region: region)
        let date = update?.date.convertTo(region: region)
        let now = date?.toFormat("HH:mm MM-dd", locale: region.locale)
        return now
    }

    /// 日期时间 yyyy-MM-dd HH:mm:ss
    ///
    /// - Returns: 本地时间
    func allDateString() -> String? {
        let region = Region.current
        let update = self.toISODate(region: region)
        let date = update?.date.convertTo(region: region)
        let now = date?.toFormat("yyyy-MM-dd HH:mm:ss", locale: region.locale)
        return now
    }

    /// 日期 yyyy-MM-dd
    ///
    /// - Returns: 本地时间
    func dateDayString() -> String? {
        let region = Region.current
        let update = self.toISODate(region: region)
        let date = update?.date.convertTo(region: region)
        let now = date?.toFormat("yyyy-MM-dd", locale: region.locale)
        return now
    }

    /// 日期 yyyy.MM.dd
    ///
    /// - Returns: 本地时间
    func dotDateString() -> String? {
        let region = Region.current
        let update = self.toISODate(region: region)
        let date = update?.date.convertTo(region: region)
        let now = date?.toFormat("yyyy.MM.dd", locale: region.locale)
        return now
    }

    /**
     时间戳转为时间

     - returns: 时间字符串
     */
    func timeStampToString() -> String {
        let string = NSString(string: self)
        let timeSta: TimeInterval = string.doubleValue / 1000.0
        let date = Date(timeIntervalSince1970: timeSta)
        return SharedDateFormatters.standard.string(from: date)
    }

    /**
     时间戳转为NSDate

     - returns: NSDate
     */
    func timeStampToDate() -> Date {
        let string = NSString(string: self)
        let timeSta: TimeInterval = string.doubleValue
        let date = Date(timeIntervalSince1970: timeSta)
        return date
    }

    /**
     时间转为时间戳

     - returns: 时间戳字符串
     */
    func stringToTimeStamp() -> String {
        guard let date = SharedDateFormatters.standard.date(from: self) else {
            return "0"
        }
        return String(Int(date.timeIntervalSince1970))
    }


    /**
     时间戳处理(当前时间比较)

     - returns: 对比时间
     */
    func compareCurrentTime() -> String {
        guard let timeDate = SharedDateFormatters.standard.date(from: self) else {
            return self
        }
        let currentDate = Date()
        let timeInterval: TimeInterval = currentDate.timeIntervalSince(timeDate)

        var temp: Double = 0
        var result = String()
        if timeInterval/60 < 1 {
            result = "刚刚"
        } else if ((timeInterval/60)<60){
            temp = timeInterval/60
            result = String(format:"%ld分钟前", Int(temp))

        } else if ((timeInterval/60/60)<24){
            temp = timeInterval/60/60
            result = String(format:"%ld小时前", Int(temp))

        } else if ((timeInterval/60/60/24)<30){
            temp = timeInterval/60/60/24
            result = String(format:"%ld天前", Int(temp))

        } else if ((timeInterval/60/60/24/30)<12){
            temp = timeInterval/60/60/24/30
            result = String(format:"%ld月前", Int(temp))

        } else {
            temp = timeInterval/60/60/24/30/12;
            result = String(format:"%ld年前", Int(temp))
        }

        return result
    }


    /**
     传入cell文本内容，解析成元素为昵称的数组

     - returns: 昵称数组
     */
    func checkAtUserNickname() -> [String]? {
        do {
            let pattern = "@\\S*"
            let regex = try NSRegularExpression(pattern: pattern, options: NSRegularExpression.Options.caseInsensitive)
            let results = regex.matches(in: self, options: NSRegularExpression.MatchingOptions(rawValue: 0), range: NSMakeRange(0, self.length))

            var resultStrings = [String]()
            for result in results {
                resultStrings.append(String((self as NSString).substring(with: result.range)))
            }
            return resultStrings
        }
        catch {
            return nil
        }
    }


    func validNumber() -> Bool{
        do {
            let pattern = "^[0-9]*$"
            let regex = try NSRegularExpression(pattern: pattern, options: NSRegularExpression.Options.caseInsensitive)
            let results = regex.matches(in: self, options: NSRegularExpression.MatchingOptions(rawValue: 0), range: NSMakeRange(0, self.length))

            return results.count > 0

        }catch {
            return false
        }

    }


    /// 获取文本的最大高度
    func getTextMaxHeigh(_ font: UIFont, width:CGFloat) -> CGFloat {
        let normalText = NSString.init(string: self)
        let size = CGSize(width: width, height: 1000)
        let dic: [NSAttributedString.Key: Any] = [NSAttributedString.Key(rawValue: NSAttributedString.Key.font.rawValue): font]
        let stringSize = normalText.boundingRect(with: size, options: .usesLineFragmentOrigin, attributes: dic, context:nil).size
        return stringSize.height
    }

    /// 获取文本的最大宽度
    func getTextMaxWidth(_ font: UIFont, height: CGFloat) -> CGFloat {
        let normalText = NSString.init(string: self)
        let size = CGSize(width: 1000, height: height)
        let dic:[NSAttributedString.Key: Any] = [NSAttributedString.Key(rawValue: NSAttributedString.Key.font.rawValue): font]
        let stringSize = normalText.boundingRect(with: size, options: .usesLineFragmentOrigin, attributes: dic, context:nil).size
        return stringSize.width
    }
}

extension Date {
    /// 生成数据库统一使用的秒级时间字符串。
    var chatTimestampString: String {
        SharedDateFormatters.standard.string(from: self)
    }
}

// MARK: - 当前时间比较

extension String {

    func detailDate24Week(time: Double, format: String = "yyyy-MM-dd HH:mm:ss") -> String{
        let timeInterval = TimeInterval(time / 1000.0)
        let confromTimeDate = Date(timeIntervalSince1970: timeInterval)
        var calender = Calendar.current
        calender.locale = Locale(identifier: "zh_CN")
        calender.timeZone = TimeZone(secondsFromGMT: +28800) ?? .current
        calender.firstWeekday = 1

        let unitFlags: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .weekday, .weekOfYear]
        let comp2 = calender.dateComponents(unitFlags, from: confromTimeDate)
        let hourVal = comp2.hour ?? 0
        let minuteVal = comp2.minute ?? 0
        let hour = String(format: "%02d", hourVal)
        let minute = String(format: "%02d", minuteVal)

        let timeWeek = calender.component(.weekOfYear, from: confromTimeDate)
        let systimeWeek = calender.component(.weekOfYear, from: Date())

        if calender.isDateInToday(confromTimeDate) {
            return AppStrings.dateToday + " \(hour):\(minute)"
        } else if calender.isDateInYesterday(confromTimeDate) {
            return AppStrings.dateYesterday + " \(hour):\(minute)"
        } else if timeWeek == systimeWeek {
            let weeks = [AppStrings.dateSunday,
                         AppStrings.dateMonday,
                         AppStrings.dateTuesday,
                         AppStrings.dateWednesday,
                         AppStrings.dateThursday,
                         AppStrings.dateFriday,
                         AppStrings.dateSaturday]
            let weekdayIndex = max(1, min(7, comp2.weekday ?? 1)) - 1
            return weeks[weekdayIndex]
        } else {
            return SharedDateFormatters.monthDay.string(from: confromTimeDate)
        }
    }

    //MARK: - 时间格式转换"YYYY-MM-dd HH:mm:ss"
    func getCurrentTime(timeNum:Double , format:String) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = DateFormatter.Style.medium
        formatter.timeStyle = DateFormatter.Style.short
        formatter.dateFormat = format
        let timeInterval = TimeInterval(timeNum / 1000.0)
        let confromTimesp = NSDate(timeIntervalSince1970:timeInterval)
        let confromTimespStr = formatter.string(from: confromTimesp as Date)
        return confromTimespStr
    }
}

