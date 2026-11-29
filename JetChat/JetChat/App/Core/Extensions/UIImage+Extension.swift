//
//  UIImage+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

extension UIImage {

    /// 聊天气泡图片 .9 拉伸切片
    public func stretchableImage(centerStretchScale: CGFloat = 0.65) -> UIImage {
        let top = size.height - 8
        let left = size.width / 2 - 2
        let right = size.width / 2 + 2
        let bottom = size.height - 4
        return resizableImage(withCapInsets: UIEdgeInsets(top: top, left: left, bottom: bottom, right: right), resizingMode: .stretch)
    }
}
