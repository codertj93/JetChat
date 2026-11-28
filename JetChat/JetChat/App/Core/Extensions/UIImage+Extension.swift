//
//  UIImage+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

extension UIImage {

    /// 使用指定纯色生成 1x1 纯色位图
    public class func imageWithColor(_ color: UIColor, size: CGSize = CGSize(width: 1, height: 1)) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    /// 聊天气泡图片 .9 拉伸切片
    public func stretchableImage(centerStretchScale: CGFloat = 0.65) -> UIImage {
        let top = size.height - 8
        let left = size.width / 2 - 2
        let right = size.width / 2 + 2
        let bottom = size.height - 4
        return resizableImage(withCapInsets: UIEdgeInsets(top: top, left: left, bottom: bottom, right: right), resizingMode: .stretch)
    }

    /// 按照指定边缘边距进行拉伸切片
    public func stretchableImage(edgeInsets: UIEdgeInsets) -> UIImage {
        return resizableImage(withCapInsets: edgeInsets, resizingMode: .stretch)
    }
}
