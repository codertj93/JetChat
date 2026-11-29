//
//  ChatKeyboard+Extensions.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/14.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation
import UIKit

// MARK: - NSNotificationName

public extension NSNotification.Name {
    /// 点击聊天空白处或滚动列表时收起键盘的通知
    static let chatKeyboardNeedHide = Notification.Name("chatKeyboardNeedHideNotification")
    /// 聊天输入框内容变化通知
    static let chatKeyboardChanged = Notification.Name("chatKeyboardChangedNotification")
}

// MARK: - Emoji Bundle URL

public extension URL {
    /// Apple Emoji 资源 plist URL
    static let kAppleEmojiURL = URL(fileURLWithPath: Bundle.main.path(forResource: "Emoticons.bundle/com.apple.emoji/info", ofType: "plist")!)
    /// 微信自定义表情资源 plist URL
    static let kWeChatEmojiURL = URL(fileURLWithPath: Bundle.main.path(forResource: "Expression.bundle/Expression", ofType: "plist")!)
}

// MARK: - Emoji Hex Scanner (iOS 17.6+ Modern Scanner API)

public extension String {

    /// 将十六进制 Unicode 码点字符串解析为 Emoji 字符（使用现代 `scanHexInt64` 替代已废弃的 `scanHexInt32`）
    static func scannerEmoji(_ code: String = "") -> String {
        guard !code.isEmpty else {
            return "🙂"
        }
        var hexValue: UInt64 = 0
        guard Scanner(string: code).scanHexInt64(&hexValue),
              let scalar = UnicodeScalar(UInt32(truncatingIfNeeded: hexValue)) else {
            return "🙂"
        }
        return String(Character(scalar))
    }
}

// MARK: - UITextView Emotion RichText Serialization

extension UITextView {

    /// 将 `UITextView` 中的富文本（含 `ChatEmotionAttachment` 表情附件）还原为纯文本消息字符串（如 `你好[微笑]`）
    func getEmotionString() -> String {
        let attrMStr = NSMutableAttributedString(attributedString: attributedText)
        let fullRange = NSRange(location: 0, length: attrMStr.length)

        // 逆序遍历替换，防止替换后后续 range 发生偏移导致漏替或越界
        var replacements: [(NSRange, String)] = []
        attrMStr.enumerateAttributes(in: fullRange, options: []) { dict, range, _ in
            if let attachment = dict[.attachment] as? ChatEmotionAttachment,
               let emotionText = attachment.text {
                replacements.append((range, emotionText))
            }
        }
        for (range, emotionText) in replacements.reversed() {
            attrMStr.replaceCharacters(in: range, with: emotionText)
        }

        return attrMStr.string
    }

    /// 向 `UITextView` 当前光标处插入自定义表情图片附件
    func insertEmotion(emotion: ChatEmoticon) {
        guard !emotion.isSpace else { return }

        if emotion.isDelete {
            deleteBackward()
            return
        }

        guard let imgPath = emotion.imgPath,
              let image = ChatFindEmotion.shared.cachedImage(forPath: imgPath) else {
            return
        }

        let currentFont = self.font ?? UIFont.systemFont(ofSize: 15.0)
        let currentColor = self.textColor ?? .label

        let attachment = ChatEmotionAttachment()
        attachment.text = emotion.text
        attachment.image = image
        attachment.bounds = CGRect(x: 0, y: -4, width: currentFont.lineHeight, height: currentFont.lineHeight)

        let attrImageStr = NSMutableAttributedString(attachment: attachment)
        attrImageStr.addAttributes([
            .font: currentFont,
            .foregroundColor: currentColor
        ], range: NSRange(location: 0, length: attrImageStr.length))

        let attrMStr = NSMutableAttributedString(attributedString: attributedText)
        let range = selectedRange
        attrMStr.replaceCharacters(in: range, with: attrImageStr)
        attrMStr.addAttributes([
            .font: currentFont,
            .foregroundColor: currentColor
        ], range: NSRange(location: 0, length: attrMStr.length))

        attributedText = attrMStr
        selectedRange = NSRange(location: range.location + 1, length: 0)
    }
}
