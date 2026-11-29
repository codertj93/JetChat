//
//  JTHUDDelegate.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// JTHUD 状态及生命周期回调协议
@objc public protocol JTHUDDelegate: AnyObject {
    /// HUD 完成完全隐藏动画并从视图树移除后回调
    @objc optional func hudWasHidden(_ hud: JTHUD)

    /// HUD 完成完全显示动画后回调
    @objc optional func hudWasShown(_ hud: JTHUD)
}
