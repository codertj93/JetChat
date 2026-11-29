//
//  ChatFindEmotion.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/22.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import AttributedString

/// 富文本缓存包装盒（供 `NSCache` 存储值类型 `ASAttributedString`）
private final class ASAttributedStringCacheBox: NSObject {
    let value: ASAttributedString
    init(_ value: ASAttributedString) {
        self.value = value
    }
}

/// 聊天表情与富文本解析引擎（基于纯 Swift `AttributedString` 库构建，内置图元内存池与富文本缓存）
class ChatFindEmotion: NSObject {
    // MARK: - 单例
    static let shared: ChatFindEmotion = ChatFindEmotion()

    /// 预编译微信自定义表情匹配正则（如 `[微笑]`）
    private static let emotionRegex: NSRegularExpression? = {
        return try? NSRegularExpression(pattern: "\\[.*?\\]", options: [])
    }()

    /// 表情小图标内存缓存池（避免滚动与输入时主线程高频 `UIImage(contentsOfFile:)` 磁盘 I/O）
    private let emotionImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 256
        return cache
    }()

    /// 图文混排富文本结果缓存池（消除 `heightForRowAt` 与 `cellForRowAt` 的重复正则匹配与排版开销）
    private let attributedTextCache: NSCache<NSString, ASAttributedStringCacheBox> = {
        let cache = NSCache<NSString, ASAttributedStringCacheBox>()
        cache.countLimit = 2_000
        return cache
    }()

    /// 从内存缓存池获取表情图片，未命中时加载并缓存
    func cachedImage(forPath path: String) -> UIImage? {
        let key = path as NSString
        if let cached = emotionImageCache.object(forKey: key) {
            return cached
        }
        guard let image = UIImage(contentsOfFile: path) else {
            return nil
        }
        emotionImageCache.setObject(image, forKey: key)
        return image
    }

    // MARK: - 基于 AttributedString 构建图文混排富文本

    /// 使用 `AttributedString` 库将包含 `[表情]` 标签的字符串解析为 `ASAttributedString`
    /// - Parameters:
    ///   - text: 原始聊天文本
    ///   - font: 文本字体
    ///   - textColor: 文本颜色
    /// - Returns: 声明式 `ASAttributedString` 富文本对象
    func buildAttributedText(text: String?, font: UIFont, textColor: UIColor? = nil) -> ASAttributedString? {
        guard let text = text else { return nil }

        let colorKey = textColor?.description ?? "nil"
        let cacheKey = "\(text)|\(font.pointSize)|\(colorKey)" as NSString
        if let cachedBox = attributedTextCache.object(forKey: cacheKey) {
            return cachedBox.value
        }

        var baseAttributes: [ASAttributedString.Attribute] = [.font(font)]
        if let textColor = textColor {
            baseAttributes.append(.foreground(textColor))
        }

        guard let regex = Self.emotionRegex else {
            let plain = ASAttributedString(string: text, with: baseAttributes)
            attributedTextCache.setObject(ASAttributedStringCacheBox(plain), forKey: cacheKey)
            return plain
        }

        let nsText = text as NSString
        let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length))
        guard !matches.isEmpty else {
            let plain = ASAttributedString(string: text, with: baseAttributes)
            attributedTextCache.setObject(ASAttributedStringCacheBox(plain), forKey: cacheKey)
            return plain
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
               let image = cachedImage(forPath: imgPath) {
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

        attributedTextCache.setObject(ASAttributedStringCacheBox(result), forKey: cacheKey)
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
