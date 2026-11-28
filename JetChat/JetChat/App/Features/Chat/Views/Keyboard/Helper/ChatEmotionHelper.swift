//
//  ChatEmotionHelper.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/21.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天表情解析与映射帮助类，支持 Emoji 编码查找、微信表情转换与本地资源路径映射。
class ChatEmotionHelper: NSObject {

    /// 内存缓存：避免每次切换表情或匹配正则时重复从磁盘解析 plist
    private static let cachedAppleEmotions: [ChatEmoticon] = {
        var emotions: [ChatEmoticon] = []
        guard let root = NSDictionary(contentsOf: .kAppleEmojiURL),
              let array = root["emoticons"] as? [[String: String]] else {
            return emotions
        }
        var index = 0
        for dict in array {
            emotions.append(ChatEmoticon(dict: dict))
            index += 1
            if index == 23 {
                emotions.append(ChatEmoticon(isDelete: true))
                index = 0
            }
        }
        return addEmptyEmotion(emotiions: emotions)
    }()

    private static let cachedWeChatEmotions: [ChatEmoticon] = {
        var emotions: [ChatEmoticon] = []
        guard let plistPath = Bundle.main.path(forResource: "Expression", ofType: "plist"),
              let array = NSArray(contentsOfFile: plistPath) as? [[String: String]] else {
            return emotions
        }
        var index = 0
        for dict in array {
            emotions.append(ChatEmoticon(dict: dict))
            index += 1
            if index == 23 {
                emotions.append(ChatEmoticon(isDelete: true))
                index = 0
            }
        }
        return addEmptyEmotion(emotiions: emotions)
    }()

    /// O(1) 表情文本到图片路径映射表
    private static let weChatEmotionPathMap: [String: String] = {
        var map: [String: String] = [:]
        for emotion in cachedWeChatEmotions {
            if let text = emotion.text, let imgPath = emotion.imgPath {
                map[text] = imgPath
            }
        }
        return map
    }()

    // MARK: - 获取Apple表情模型数组
    class func getAppleAllEmotions() -> [ChatEmoticon] {
        return cachedAppleEmotions
    }

    // MARK: - 获取WeChat表情模型数组
    class func getWeChatAllEmotions() -> [ChatEmoticon] {
        return cachedWeChatEmotions
    }

    // MARK: - O(1) 查找表情图片路径
    class func findWeChatEmotionPath(for code: String) -> String? {
        return weChatEmotionPathMap[code]
    }

    // 添加空白表情
    fileprivate class func addEmptyEmotion(emotiions: [ChatEmoticon]) -> [ChatEmoticon] {
        var emos = emotiions
        let count = emos.count % 24
        if count == 0 {
            return emos
        }
        for _ in count..<23 {
            emos.append(ChatEmoticon(isSpace: true))
        }
        emos.append(ChatEmoticon(isDelete: true))
        return emos
    }

    class func getImagePath(emotionName: String?) -> String? {
        guard let emotionName, !emotionName.isEmpty else { return nil }
        return Bundle.main.path(
            forResource: emotionName,
            ofType: "png",
            inDirectory: "Expression.bundle"
        )
    }
}
