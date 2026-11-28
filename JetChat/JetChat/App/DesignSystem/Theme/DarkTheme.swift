//
//  DarkTheme.swift
//  JetChat
//
//  Created by Jett on 2022/4/30.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import RxSwift
import SwiftTheme

/// 黑夜/深色模式主题配色与样式实现
struct DarkTheme: Theme {

    // MARK: - **************************** Dark Color ****************************

    // MARK: - 导航栏
    /// 导航栏背景色   黑-> 10171B
    var navBackgroundColor = UIColor.Color_Black_10171B

    // MARK: - TabBar
    /// TabBar背景色 黑-> 181D21
    var tabBackgroundColor = UIColor.Color_Black_181D21

    // MARK: - 背景色
    /// 一级模块背景色     黑 -> 181D21 白 -> FFFFFF
    var backgroundColor1 = UIColor.Color_Black_181D21

    /// 二级模块背景色     黑 -> 252D33 白 -> F6F6F6
    var backgroundColor2 = UIColor.Color_Black_252D33

    /// 三级模块背景色   黑 -> FFFFFF 白 -> 000000
    var backgroundColor3 = UIColor.Color_White_FFFFFF

    /// 黑 -> FFFFFF 白 -> F6F6F6
    var backgroundColor4 = UIColor.Color_White_FFFFFF

    /// 黑 -> 252D33 白 -> FFFFFF
    var backgroundColor5 = UIColor.Color_Black_252D33

    /// 黑 -> 2B343B 白 -> 384955
    var backgroundColor6 = UIColor.Color_Black_2B343B

    /// 黑 -> 10171B 白 -> C0C0C0
    var backgroundColor7 = UIColor.Color_Black_10171B

    /// 黑 -> 000000 白 -> F6F6F6
    var backgroundColor8 = UIColor.Color_Black_000000

    /// 黑 -> 10171B 白 -> 2C363E
    var backgroundColor9 = UIColor.Color_Black_10171B

    /// 黑 -> 2C363E 白 -> F6F6F6
    var backgroundColor10 = UIColor.Color_Black_2C363E

    /// 黑 -> 0F1317 白 -> F6F6F6
    var backgroundColor11 = UIColor.Color_Black_0F1317

    /// 黑 -> 2C363E 白 -> FFFFFF
    var backgroundColor12 = UIColor.Color_Black_2C363E

    /// 黑 -> 272D34 白 -> F7F7F7
    var backgroundColor13 = UIColor.Color_Black_272D34

    /// 黑 -> 272D34 白 -> F8F8F8
    var backgroundColor14 = UIColor.Color_Black_272D34

    /// 黑 -> 10171B 白 -> CCCCCC
    var backgroundColor15 = UIColor.Color_Black_10171B

    //MARK: - 边框颜色
    /// 黑 -> 1E2328 白 -> E5E5E5
    var borderColor1 = UIColor.Color_Gray_1E2328

    /// 黑 -> 5A636D 白 -> E5E5E5
    var borderColor2 = UIColor.Color_Gray_5A636D

    /// 黑 -> 12171B 白 -> F6F6F6
    var borderColor3 = UIColor.Color_Black_12171B

    /// 黑 -> 181D21 白 -> E5E5E5
    var borderColor4 = UIColor.Color_Black_181D21

    /// 黑 -> FFFFFF 白 -> E5E5E5
    var borderColor5 = UIColor.Color_White_FFFFFF

    /// 黑 -> 1E2328 白 -> F6F6F6
    var borderColor6 = UIColor.Color_Gray_1E2328

    /// 黑 -> 272E37 白 -> E5E5E5
    var borderColor7 = UIColor.Color_Gray_272E37

    /// 黑 -> 12171B 白 -> E5E5E5
    var borderColor8 = UIColor.Color_Black_12171B

    /// 黑 -> 2C363E 白 -> E5E5E5
    var borderColor9 = UIColor.Color_Black_2C363E

    // MARK: - 文本颜色 (Placeholder)
    /// 黑 -> 919191 白 -> B4B4B4
    var placeholderColor1 = UIColor.Color_Gray_919191

    /// 黑 -> 6D777C 白 -> 999999
    var placeholderColor2 = UIColor.Color_Gray_6D777C

    /// 黑 -> FFFFFF 白 -> 999999
    var placeholderColor3 = UIColor.Color_Gray_999999

    // MARK: - 文本颜色 (TextColor)
    /// 黑 -> FFFFFF 白 -> 000000
    var mainTextColor1 = UIColor.Color_White_FFFFFF

    /// 黑 -> 5A636D 白 -> 77808A
    var mainTextColor2 = UIColor.Color_Gray_5A636D

    /// 黑 -> FFFFFF 白 -> 77808A
    var mainTextColor3 = UIColor.Color_White_FFFFFF

    /// 黑 -> 919191 白 -> 1D1E34
    var mainTextColor4 = UIColor.Color_Gray_919191

    /// 黑 -> 000000 白 -> FFFFFF
    var mainTextColor5 = UIColor.Color_Gray_919191

    /// 黑 -> 000000 白 -> 000000
    var mainTextColor6 = UIColor.Color_Black_000000

    /// 黑 -> 5A636D 白 -> B4B4B4
    var mainTextColor7 = UIColor.Color_Gray_5A636D

    /// 黑 -> FFBF27 白 -> 000000
    var mainTextColor8 = UIColor.Color_Yellow_FFBF27

    /// 黑 -> FFFFFF 白 -> 666666
    var mainTextColor9 = UIColor.Color_White_FFFFFF

    /// 黑 -> 9BA1A4 白 -> 666666
    var mainTextColor10 = UIColor.Color_Gray_9BA1A4

    /// 黑 -> FFFFFF 白 -> 1A1F24
    var mainTextColor11 = UIColor.Color_White_FFFFFF

    /// 黑 -> FFFFFF 白 -> 1890FF
    var mainTextColor12 = UIColor.Color_White_FFFFFF


    // MARK: - UIImage Configuration

    var nav_back_image = R.image.nav_back_white()!

}
