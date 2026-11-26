//
//  ChatFindEmotion.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/22.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import AttributedString

/// 聊天表情与富文本解析引擎（基于纯 Swift `AttributedString` 库构建）
class ChatFindEmotion: NSObject {
    // MARK: - 单例
    static let shared: ChatFindEmotion = ChatFindEmotion()

    /// 预编译微信自定义表情匹配正则（如 `[微笑]`）
    private static let emotionRegex: NSRegularExpression? = {
        return try? NSRegularExpression(pattern: "\\[.*?\\]", options: [])
    }()

    // MARK: - 基于 AttributedString 构建图文混排富文本

    /// 使用 `AttributedString` 库将包含 `[表情]` 标签的字符串解析为 `ASAttributedString`
    /// - Parameters:
    ///   - text: 原始聊天文本
    ///   - font: 文本字体
    ///   - textColor: 文本颜色
    /// - Returns: 声明式 `ASAttributedString` 富文本对象
    func buildAttributedText(text: String?, font: UIFont, textColor: UIColor? = nil) -> ASAttributedString? {
        guard let text = text else { return nil }

        var baseAttributes: [ASAttributedString.Attribute] = [.font(font)]
        if let textColor = textColor {
            baseAttributes.append(.foreground(textColor))
        }

        guard let regex = Self.emotionRegex else {
            return ASAttributedString(string: text, with: baseAttributes)
        }

        let nsText = text as NSString
        let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length))
        guard !matches.isEmpty else {
            return ASAttributedString(string: text, with: baseAttributes)
        }

        var result = ASAttributedString(string: "", with: baseAttributes)
        var currentIndex = 0
        let emojiBounds = CGRect(x: 0, y: -4, width: font.lineHeight, height: font.lineHeight)

        for match in matches {
            if match.range.location > currentIndex {
                let prefixRange = NSRange(location: currentIndex, length: match.range.location - currentIndex)
                let prefixStr = nsText.substring(with: prefixRange)
                result += ASAttributedString(string: prefixStr, with: baseAttributes)
            }

            let emojiCode = nsText.substring(with: match.range)
            if let imgPath = findImagePath(emojiCode: emojiCode),
               let image = UIImage(contentsOfFile: imgPath) {
                let attachment: ASAttributedString = "\(.image(image, bounds: emojiBounds))"
                result += attachment
            } else {
                result += ASAttributedString(string: emojiCode, with: baseAttributes)
            }
            currentIndex = match.range.location + match.range.length
        }

        if currentIndex < nsText.length {
            let suffixRange = NSRange(location: currentIndex, length: nsText.length - currentIndex)
            let suffixStr = nsText.substring(with: suffixRange)
            result += ASAttributedString(string: suffixStr, with: baseAttributes)
        }

        return result
    }

    /// 兼容返回 `NSMutableAttributedString`
    func findAttrStr(text: String?, font: UIFont, textColor: UIColor? = nil) -> NSMutableAttributedString? {
        guard let asAttr = buildAttributedText(text: text, font: font, textColor: textColor) else {
            return nil
        }
        return NSMutableAttributedString(attributedString: asAttr.value)
    }

    /// O(1) 哈希表查找表情图片路径
    func findImagePath(emojiCode: String) -> String? {
        return ChatEmotionHelper.findWeChatEmotionPath(for: emojiCode)
    }
}
