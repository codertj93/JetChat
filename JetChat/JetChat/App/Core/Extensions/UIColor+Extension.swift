//
//  UIColor+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2018/8/30.
//  Copyright © 2018 Jett. All rights reserved.
//

import UIKit

extension UIColor {

    /// 16 进制字符串转 UIColor（支持带 # 或不带 # 的 6 位十六进制）
    /// - Parameter hex: 16 进制颜色字符串，如 "FFFFFF" 或 "#1FB922"
    /// - Returns: UIColor 实例
    public class func colorWithHexStr(_ hex: String) -> UIColor {
        var cString = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        if cString.hasPrefix("#") {
            cString.removeFirst()
        }

        guard cString.count == 6 else {
            return UIColor.clear
        }

        var rgbValue: UInt64 = 0
        Scanner(string: cString).scanHexInt64(&rgbValue)

        let red = CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0
        let green = CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0
        let blue = CGFloat(rgbValue & 0x0000FF) / 255.0

        return UIColor(red: red, green: green, blue: blue, alpha: 1.0)
    }

    /// 16 进制数值快速初始化颜色
    public convenience init(hexValue: Int, alpha: CGFloat = 1.0) {
        let red = CGFloat((hexValue & 0xFF0000) >> 16) / 255.0
        let green = CGFloat((hexValue & 0x00FF00) >> 8) / 255.0
        let blue = CGFloat(hexValue & 0x0000FF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }

    /// RGB 颜色快捷构造
    public class func rgb(r: CGFloat, g: CGFloat, b: CGFloat) -> UIColor {
        return UIColor(red: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: 1.0)
    }

    /// RGB 颜色快捷构造（大写兼容）
    public class func RGB(r: CGFloat, g: CGFloat, b: CGFloat) -> UIColor {
        return rgb(r: r, g: g, b: b)
    }

    /// RGBA 颜色快捷构造
    public class func rgba(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) -> UIColor {
        return UIColor(red: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
    }

    /// RGBA 颜色快捷构造（大写兼容）
    public class func RGBA(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) -> UIColor {
        return rgba(r: r, g: g, b: b, a: a)
    }

    /// 随机颜色（调试使用）
    public class func randomColor() -> UIColor {
        let red = CGFloat(arc4random_uniform(256))
        let green = CGFloat(arc4random_uniform(256))
        let blue = CGFloat(arc4random_uniform(256))
        return rgb(r: red, g: green, b: blue)
    }

    /// App 品牌主题绿色 (#1FB922)
    public class func appThemeHexColor() -> UIColor {
        return colorWithHexStr("1FB922")
    }

    /// HUD 背景半透明黑
    public class func hudBackgroundColor() -> UIColor {
        return UIColor.black.withAlphaComponent(0.7)
    }

    /// TabBar 标题常规未选中颜色 (#AAAAAA)
    public class func tabBarTitleNormalColor() -> UIColor {
        return colorWithHexStr("AAAAAA")
    }

    /// TabBar 标题选中高亮颜色 (#1FB922)
    public class func tabBarTitleSelectColor() -> UIColor {
        return colorWithHexStr("1FB922")
    }
}
