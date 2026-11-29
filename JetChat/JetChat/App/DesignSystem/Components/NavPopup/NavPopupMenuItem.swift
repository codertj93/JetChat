//
//  NavPopupMenuItem.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/2.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation

/// 导航栏右上角下拉气泡菜单项数据模型。
public struct NavPopupMenuItem: Equatable {
    /// 菜单项标题
    public let title: String
    /// 左侧图标资源名称（为空或空白字符串时隐藏图标并居中展示文字）
    public let iconName: String?
    /// 是否显示底部分割线
    public let showsSeparator: Bool

    public init(title: String, iconName: String? = nil, showsSeparator: Bool = true) {
        self.title = title
        self.iconName = iconName
        self.showsSeparator = showsSeparator
    }
}
