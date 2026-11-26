//
//  FYLightTheme.swift
//  FY-JetChat
//
//  Created by Jett on 2022/4/30.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import RxSwift
import SwiftTheme

struct FYLightTheme: Theme {

    // MARK: - **************************** Light Color ****************************

    // MARK: - 导航栏
    /// 导航栏背景色   白-> 696969
    var FYColor_Nav_BackgroundColor = UIColor.Color_Gray_696969

    // MARK: - TabBar
    /// TabBar背景色  白-> FFFFFF
    var FYColor_Tab_BackgroundColor = UIColor.Color_White_FFFFFF

    // MARK: - 背景色
    /// 一级模块背景色     黑 -> 181D21 白 -> FFFFFF
    var FYColor_BackgroundColor_V1 = UIColor.Color_White_FFFFFF

    /// 二级模块背景色     黑 -> 252D33 白 -> F6F6F6
    var FYColor_BackgroundColor_V2 = UIColor.Color_Gray_F6F6F6

    /// 三级模块背景色   黑 -> FFFFFF 白 -> 000000
    var FYColor_BackgroundColor_V3 = UIColor.Color_Black_000000

    /// 黑 -> FFFFFF 白 -> F6F6F6
    var FYColor_BackgroundColor_V4 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 252D33 白 -> FFFFFF
    var FYColor_BackgroundColor_V5 = UIColor.Color_White_FFFFFF

    /// 黑 -> 2B343B 白 -> 384955
    var FYColor_BackgroundColor_V6 = UIColor.Color_Gray_384955

    /// 黑 -> 10171B 白 -> C0C0C0
    var FYColor_BackgroundColor_V7 = UIColor.Color_Gray_C0C0C0

    /// 黑 -> 000000 白 -> F6F6F6
    var FYColor_BackgroundColor_V8 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 10171B 白 -> 2C363E
    var FYColor_BackgroundColor_V9 = UIColor.Color_Black_2C363E

    /// 黑 -> 2C363E 白 -> F6F6F6
    var FYColor_BackgroundColor_V10 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 0F1317 白 -> F6F6F6
    var FYColor_BackgroundColor_V11 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 2C363E 白 -> FFFFFF
    var FYColor_BackgroundColor_V12 = UIColor.Color_White_FFFFFF

    /// 黑 -> 272D34 白 -> F7F7F7
    var FYColor_BackgroundColor_V13 = UIColor.Color_Gray_F7F7F7

    /// 黑 -> 272D34 白 -> F8F8F8
    var FYColor_BackgroundColor_V14 = UIColor.Color_Gray_F8F8F8

    /// 黑 -> 10171B 白 -> CCCCCC
    var FYColor_BackgroundColor_V15 = UIColor.Color_Gray_CCCCCC

    //MARK: - 边框颜色
    /// 黑 -> 1E2328 白 -> E5E5E5
    var FYColor_BorderColor_V1 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> 5A636D 白 -> E5E5E5
    var FYColor_BorderColor_V2 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> 12171B 白 -> F6F6F6
    var FYColor_BorderColor_V3 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 181D21 白 -> E5E5E5
    var FYColor_BorderColor_V4 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> FFFFFF 白 -> E5E5E5
    var FYColor_BorderColor_V5 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> 1E2328 白 -> F6F6F6
    var FYColor_BorderColor_V6 = UIColor.Color_Gray_F6F6F6

    /// 黑 -> 272E37 白 -> E5E5E5
    var FYColor_BorderColor_V7 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> 12171B 白 -> E5E5E5
    var FYColor_BorderColor_V8 = UIColor.Color_Gray_E5E5E5

    /// 黑 -> 2C363E 白 -> E5E5E5
    var FYColor_BorderColor_V9 = UIColor.Color_Gray_E5E5E5

    // MARK: - 文本颜色 (Placeholder)
    /// 黑 -> 919191 白 -> B4B4B4
    var FYColor_Placeholder_Color_V1 = UIColor.Color_Gray_B4B4B4

    /// 黑 -> 6D777C 白 -> 999999
    var FYColor_Placeholder_Color_V2 = UIColor.Color_Gray_999999

    /// 黑 -> FFFFFF 白 -> 999999
    var FYColor_Placeholder_Color_V3 = UIColor.Color_Gray_999999

    // MARK: - 文本颜色 (TextColor)
    /// 黑 -> FFFFFF 白 -> 000000
    var FYColor_Main_TextColor_V1 = UIColor.Color_Black_000000

    /// 黑 -> 5A636D 白 -> 77808A
    var FYColor_Main_TextColor_V2 = UIColor.Color_Gray_77808A

    /// 黑 -> FFFFFF 白 -> 77808A
    var FYColor_Main_TextColor_V3 = UIColor.Color_Gray_77808A

    /// 黑 -> 919191 白 -> 1D1E34
    var FYColor_Main_TextColor_V4 = UIColor.Color_Black_1D1E34

    /// 黑 -> 000000 白 -> FFFFFF
    var FYColor_Main_TextColor_V5 = UIColor.Color_White_FFFFFF

    /// 黑 -> 000000 白 -> 000000
    var FYColor_Main_TextColor_V6 = UIColor.Color_Black_000000

    /// 黑 -> 5A636D 白 -> B4B4B4
    var FYColor_Main_TextColor_V7 = UIColor.Color_Gray_B4B4B4

    /// 黑 -> FFBF27 白 -> 000000
    var FYColor_Main_TextColor_V8 = UIColor.Color_Black_000000

    /// 黑 -> FFFFFF 白 -> 666666
    var FYColor_Main_TextColor_V9 = UIColor.Color_Gray_666666

    /// 黑 -> 9BA1A4 白 -> 666666
    var FYColor_Main_TextColor_V10 = UIColor.Color_Gray_666666

    /// 黑 -> FFFFFF 白 -> 1A1F24
    var FYColor_Main_TextColor_V11 = UIColor.Color_Gray_1A1F24

    /// 黑 -> FFFFFF 白 -> 1890FF
    var FYColor_Main_TextColor_V12 = UIColor.Color_Blue_1890FF

    // MARK: - UIImage Configuration

    var nav_back_image = R.image.nav_back_black()!
}
